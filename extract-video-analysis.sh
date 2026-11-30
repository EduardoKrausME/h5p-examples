#!/usr/bin/env bash
# Run from the repository root: bash extract-video-analysis.sh --scenes --zip
set -euo pipefail

for cmd in git python3 ffmpeg; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Missing dependency: $cmd" >&2; exit 1; }
done

python3 - "$@" <<'PY'
import argparse
import datetime
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

parser = argparse.ArgumentParser(description="Collect visual and technical evidence from videos in a Git repository.")
parser.add_argument("--interval", type=float, default=5, help="Target interval between regular frames in seconds (default: 5).")
parser.add_argument("--max-frames", type=int, default=48, help="Maximum regular frames per video (default: 48).")
parser.add_argument("--scenes", action="store_true", help="Detect scene changes and collect up to 24 additional frames.")
parser.add_argument("--only", action="append", default=[], metavar="PATH", help="Analyze only this repository-relative file; repeat for multiple files.")
parser.add_argument("--zip", action="store_true", help="Create a ZIP of the generated evidence.")
parser.add_argument("--max-size", type=int, default=1280, help="Maximum image width or height; 0 keeps original resolution.")
args = parser.parse_args()
if not math.isfinite(args.interval) or args.interval <= 0 or args.max_frames < 1 or args.max_size < 0 or args.max_size == 1:
    parser.error("Use a positive interval and frame limit; max-size must be 0 or >= 2.")

def run(cmd):
    return subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, errors="replace", check=True)

root = Path(run(["git", "rev-parse", "--show-toplevel"]).stdout.strip())
os.chdir(root)
output = root / "-h5p-video-analysis"
output.mkdir(exist_ok=True)
stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
dest = output / stamp
dest.mkdir()
videos = {".mp4", ".m4v", ".webm", ".mov", ".mkv", ".avi", ".mpg", ".mpeg",
          ".ogv", ".ogg", ".wmv", ".flv", ".3gp", ".3g2", ".ts", ".mts",
          ".m2ts", ".vob", ".asf", ".f4v", ".mxf", ".m2v", ".h264", ".hevc"}
archives = {".h5p", ".zip"}
subtitles = {".vtt", ".srt", ".ass", ".ssa", ".ttml"}
report = {
    "git_commit": run(["git", "rev-parse", "HEAD"]).stdout.strip(),
    "ffmpeg": run(["ffmpeg", "-version"]).stdout.splitlines()[0],
    "metadata_source": "ffmpeg -i",
    "settings": vars(args), "videos": [], "packages": [], "failures": [], "skipped": []
}

def write_json(path, data):
    path.write_text(json.dumps(data, ensure_ascii=True, indent=2) + "\n", encoding="utf-8")

def failure(source, exc):
    detail = getattr(exc, "stderr", None) or str(exc)
    report["failures"].append({"source": source, "error": detail[-4000:]})
    print("ERROR:", source, "\n" + detail[-4000:], file=sys.stderr, flush=True)

def number(value):
    try:
        n = float(value)
        return n if math.isfinite(n) and n > 0 else None
    except (ValueError, TypeError):
        return None

def lfs_pointer(path):
    if path.stat().st_size > 1024:
        return False
    with path.open("rb") as f:
        return f.read(64).startswith(b"version https://git-lfs.github.com/spec/v1")

def read_video_metadata(path, source):
    # With no output specified, FFmpeg normally exits with code 1 after
    # printing the input information. Do not treat that as a probe failure.
    result = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostdin", "-loglevel", "info", "-i", str(path)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
        errors="replace", env=dict(os.environ, LC_ALL="C"))
    raw = result.stderr
    if not re.search(r"(?m)^Input #0,", raw):
        raise ValueError("FFmpeg could not read input: " + raw[-3000:])
    if result.returncode != 0 and not (
        "At least one output file must be specified" in raw
        or "Output file #0 does not contain any stream" in raw
    ):
        raise ValueError("FFmpeg input inspection failed: " + raw[-3000:])
    duration_match = re.search(r"Duration:\s*(\d+):(\d+):(\d+(?:\.\d+)?)", raw)
    duration = None
    if duration_match:
        hours, minutes, seconds = map(float, duration_match.groups())
        duration = number(hours * 3600 + minutes * 60 + seconds)
    bitrate_match = re.search(r"Duration:[^\r\n]*?\bbitrate:\s*(\d+(?:\.\d+)?)\s*kb/s", raw)
    format_match = re.search(r"(?m)^Input #0,\s*(.*?),\s*from ", raw)
    streams = []
    for match in re.finditer(
        r"(?m)^\s*Stream #0:(\d+)[^:\r\n]*:\s*(Video|Audio|Subtitle|Data|Attachment):\s*([^\r\n]+)",
        raw
    ):
        index, kind, description = match.groups()
        codec = re.match(r"([\w.-]+)", description)
        resolution = re.search(r"(?:^|,\s*)(\d+)x(\d+)(?=[\s,]|$)", description)
        fps = re.search(r"(\d+(?:\.\d+)?)\s+fps\b", description)
        rate = re.search(r"(\d+)\s+Hz\b", description)
        bitrate = re.search(r"(\d+(?:\.\d+)?)\s+kb/s\b", description)
        streams.append({
            "index": int(index), "codec_type": kind.lower(),
            "codec_name": codec.group(1) if codec else None,
            "width": int(resolution.group(1)) if resolution else None,
            "height": int(resolution.group(2)) if resolution else None,
            "fps": float(fps.group(1)) if fps else None,
            "sample_rate": int(rate.group(1)) if rate else None,
            "bit_rate": round(float(bitrate.group(1)) * 1000) if bitrate else None,
            "default": "(default)" in description,
            "attached_pic": "(attached pic)" in description,
            "description": description
        })
    metadata = {
        "source": source, "metadata_source": "ffmpeg -i",
        "format": {"filename": source, "format_name": format_match.group(1) if format_match else None,
                   "duration": duration, "size": path.stat().st_size,
                   "bit_rate": round(float(bitrate_match.group(1)) * 1000) if bitrate_match else None},
        "streams": streams
    }
    return metadata, raw.replace(str(path), source)

def estimate_duration(path, stream_index):
    # Some raw or streamed formats do not advertise a container duration.
    # Decode only the selected video stream to obtain an approximate end time.
    result = run(["ffmpeg", "-hide_banner", "-nostdin", "-loglevel", "error",
                  "-progress", "pipe:1", "-nostats", "-i", str(path),
                  "-map", "0:" + str(stream_index), "-an", "-sn", "-dn",
                  "-f", "null", "-"])
    values = re.findall(r"(?m)^out_time_us=(\d+)\s*$", result.stdout)
    return number(max(map(int, values)) / 1000000) if values else None

def scene_times(path, stream_index, duration):
    cmd = ["ffmpeg", "-hide_banner", "-nostdin", "-loglevel", "info",
           "-i", str(path), "-map", "0:" + str(stream_index), "-an", "-sn", "-dn",
           "-vf", r"setpts=PTS-STARTPTS,select=gt(scene\,0.35),showinfo",
           "-f", "null", "-"]
    result = run(cmd)
    times = []
    for value in re.findall(r"pts_time:([0-9]+(?:\.[0-9]+)?)", result.stderr):
        t = float(value)
        if t >= 0 and (duration is None or t < duration):
            times.append(t)
    times = sorted(set(times))
    return times

def sample_times(duration, fps=None):
    if not duration:
        return [0.0]
    count = min(args.max_frames, max(8, math.ceil(duration / args.interval) + 1),
                max(2, math.ceil(duration * 2) + 1))
    if count <= 1:
        return [0.0]
    # Avoid seeking beyond the last decodable frame when container duration
    # is rounded or the last packet ends after its presentation timestamp.
    margin = max(0.05, 2 / fps) if fps and fps > 0 else 0.2
    end = max(0.0, min(duration * 0.98, duration - margin))
    if not end:
        return [0.0]
    return [end * i / (count - 1) for i in range(count)]

def contact_sheets(folder, count):
    result = []
    for start in range(1, count + 1, 12):
        end = min(start + 11, count)
        name = "sheet-%04d-%04d.jpg" % (start, end)
        vf = ("scale=320:180:force_original_aspect_ratio=decrease:out_range=pc,"
              "pad=320:180:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,"
              "tile=4x3:nb_frames=%d:padding=4:margin=4:color=white,format=yuvj420p" % (end - start + 1))
        run(["ffmpeg", "-hide_banner", "-nostdin", "-loglevel", "error", "-y",
             "-start_number", str(start), "-i", str(folder / "frame-%04d.jpg"),
             "-vf", vf, "-frames:v", "1", "-c:v", "mjpeg", "-pix_fmt", "yuvj420p",
             "-color_range", "pc", "-q:v", "3", "-threads", "1",
             "-update", "1", str(folder / name)])
        result.append({"file": name, "first_frame": start, "last_frame": end})
    return result

def analyze(path, source, package=None):
    if lfs_pointer(path):
        raise ValueError("Git LFS pointer instead of video. Run git lfs pull.")
    metadata, raw = read_video_metadata(path, source)
    streams = [s for s in metadata["streams"] if s["codec_type"] == "video" and not s["attached_pic"]]
    if not streams:
        report["skipped"].append({"source": source, "reason": "No video stream."})
        return
    stream = next((s for s in streams if s["default"]), streams[0])
    idx = stream["index"]
    duration = metadata["format"]["duration"]
    metadata["duration_source"] = "container" if duration else "unknown"
    if not duration:
        try:
            duration = estimate_duration(path, idx)
            if duration:
                metadata["duration_source"] = "decoded estimate"
        except Exception as exc:
            failure(source, exc)
    metadata["format"]["duration"] = duration
    folder = dest / ("video-%05d" % (len(report["videos"]) + 1))
    folder.mkdir()
    write_json(folder / "metadata.json", metadata)
    (folder / "ffmpeg-info.txt").write_text(raw, encoding="utf-8")
    item = {"source": source, "package": package, "directory": folder.name,
            "bytes": path.stat().st_size, "duration_seconds": duration,
            "width": stream.get("width"), "height": stream.get("height"),
            "fps": stream.get("fps"), "bit_rate": metadata["format"]["bit_rate"], "video_codec": stream.get("codec_name"),
            "video_stream_index": idx, "frames": [], "sheets": [], "errors": []}
    report["videos"].append(item)
    print("VIDEO:", source, flush=True)
    times = [(t, "regular") for t in sample_times(duration, stream.get("fps"))]
    if args.scenes:
        try:
            scenes = scene_times(path, idx, duration)
            write_json(folder / "scene-times.json", scenes)
            if len(scenes) > 24:
                scenes = [scenes[round(i * (len(scenes) - 1) / 23)] for i in range(24)]
            for t in scenes:
                if all(abs(t - existing) > 0.2 for existing, _ in times):
                    times.append((t, "scene"))
        except Exception as exc:
            item["errors"].append("Scene detection failed.")
            failure(source, exc)
    for t, kind in sorted(times):
        frame_no = len(item["frames"]) + 1
        name = "frame-%04d.jpg" % frame_no
        target = folder / name
        cmd = ["ffmpeg", "-hide_banner", "-nostdin", "-loglevel", "error", "-y",
               "-ss", "%.6f" % t, "-i", str(path), "-map", "0:" + str(idx),
               "-an", "-sn", "-dn", "-frames:v", "1"]
        # H.264 commonly uses limited-range yuv420p. JPEG expects full range.
        # Specify the conversion and encoder format rather than relying on
        # automatic negotiation (notably with FFmpeg 7.x).
        if args.max_size:
            vf = ("scale=w='min(%d,iw)':h='min(%d,ih)':force_original_aspect_ratio=decrease:"
                  "force_divisible_by=2:out_range=pc,format=yuvj420p" %
                  (args.max_size, args.max_size))
        else:
            vf = "scale=iw:ih:out_range=pc,format=yuvj420p"
        cmd += ["-vf", vf, "-c:v", "mjpeg", "-pix_fmt", "yuvj420p",
                "-color_range", "pc", "-q:v", "2", "-threads", "1", "-update", "1", str(target)]
        try:
            run(cmd)
            if not target.exists() or target.stat().st_size == 0:
                raise ValueError("No frame decoded at %.6f seconds" % t)
            item["frames"].append({"file": name, "requested_seconds": round(t, 6), "type": kind})
        except Exception as exc:
            if target.exists():
                target.unlink()
            item["errors"].append("Frame at %.6f seconds failed." % t)
            failure(source, exc)
    try:
        item["sheets"] = contact_sheets(folder, len(item["frames"]))
    except Exception as exc:
        item["errors"].append("Contact sheet generation failed.")
        failure(source, exc)
    write_json(folder / "index.json", item)

def analyze_archive(path, source):
    if lfs_pointer(path):
        raise ValueError("Git LFS pointer instead of archive. Run git lfs pull.")
    with zipfile.ZipFile(path) as z:
        names = [n for n in z.infolist() if not n.is_dir()]
        members = [n for n in names if Path(n.filename).suffix.lower() in videos]
        if not members:
            return
        package_id = "package-%05d" % (len(report["packages"]) + 1)
        folder = dest / package_id
        folder.mkdir()
        package = {"source": source, "directory": package_id, "context_files": [], "video_members": len(members)}
        report["packages"].append(package)
        for n in names:
            base = Path(n.filename).name
            if base not in ("h5p.json", "content.json") and Path(base).suffix.lower() not in subtitles:
                continue
            # Use generated filenames; never extract archive paths directly.
            target = folder / ("%04d-%s" % (len(package["context_files"]) + 1, base))
            try:
                with z.open(n) as src, target.open("wb") as dst:
                    shutil.copyfileobj(src, dst)
                package["context_files"].append({"source": n.filename, "file": target.name})
            except Exception as exc:
                failure(source + "::" + n.filename, exc)
        with tempfile.TemporaryDirectory(prefix="h5p-video-") as tmp:
            for n in members:
                member_source = source + "::" + n.filename
                target = Path(tmp) / ("video" + Path(n.filename).suffix.lower())
                try:
                    with z.open(n) as src, target.open("wb") as dst:
                        shutil.copyfileobj(src, dst)
                    analyze(target, member_source, package_id)
                except Exception as exc:
                    failure(member_source, exc)
                finally:
                    if target.exists():
                        target.unlink()

# Git-tracked and non-ignored local files, including files not yet committed.
# NUL separation supports paths with spaces and Unicode.
paths = subprocess.check_output(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"])
candidates = set(os.fsdecode(p) for p in paths.split(b"\0") if p)
if args.only:
    requested = {Path(p).as_posix() for p in args.only}
    missing = requested - candidates
    if missing:
        parser.error("Requested paths not found among repository files: " + ", ".join(sorted(missing)))
    candidates &= requested
for rel in sorted(candidates):
    path = root / rel
    if rel.split("/", 1)[0] in {"video-analysis", "-h5p-video-analysis"} or path.is_symlink():
        continue
    if path.suffix.lower() not in videos | archives | subtitles:
        continue
    try:
        if not path.is_file():
            raise ValueError("File absent from working tree.")
        ext = path.suffix.lower()
        if ext in videos:
            analyze(path, rel)
        elif ext in archives:
            analyze_archive(path, rel)
        else:
            folder = dest / "subtitles"
            folder.mkdir(exist_ok=True)
            index = len(report.setdefault("subtitles", [])) + 1
            target = folder / ("%05d-%s" % (index, path.name))
            shutil.copyfile(path, target)
            report["subtitles"].append({"source": rel, "file": "subtitles/" + target.name})
    except Exception as exc:
        failure(rel, exc)

write_json(dest / "index.json", report)
with (dest / "README.txt").open("w", encoding="utf-8") as f:
    f.write("Video analysis evidence\n")
    f.write("See index.json for original paths, metadata and requested timestamps.\n")
    f.write("Each video folder contains individual frames, contact sheets, metadata.json and ffmpeg-info.txt.\n")
    f.write("Sheets are ordered left to right and top to bottom. Frame timestamps are requested seek times, not measured PTS.\n")
    f.write("Original videos and audio are not copied. Embedded H5P JSON and subtitles are included when found.\n")
    f.write("Remote URLs, ignored files, symlinks and nested archives are not downloaded or traversed.\n")
    f.write("Inspect failures in index.json before sharing the result.\n")
if args.zip:
    archive = shutil.make_archive(str(dest), "zip", root_dir=dest)
    print("ZIP:", archive)
print("Output:", dest)
print("Videos:", len(report["videos"]), "| Packages:", len(report["packages"]),
      "| Failures:", len(report["failures"]), "| Skipped:", len(report["skipped"]))
sys.exit(1 if report["failures"] else 0)
PY
