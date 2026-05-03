"""
Project data reorganization script.
Target structure:
  {date}/{group}/camera/{session}/*.bmp
  {date}/{group}/laser/sensor.txt       (AI1-07 displacement, AI1-08 velocity)
  {date}/{group}/accel/sensor.txt       (AI1-06 acceleration)
"""
import os, shutil, re

BASE = r"F:\Thin-wall modal analysis_20260430"

def p(*parts):
    return os.path.join(BASE, *parts)

def mkd(*parts):
    d = p(*parts)
    os.makedirs(d, exist_ok=True)
    return d

def move_dir(src, dst):
    """Move directory src -> dst (dst must not exist)."""
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.move(src, dst)
    print(f"  [dir]  {src.replace(BASE,'.')}  →  {dst.replace(BASE,'.')}")

def move_file(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.move(src, dst)
    print(f"  [file] {src.replace(BASE,'.')}  →  {dst.replace(BASE,'.')}")

def copy_file(src, dst):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)
    print(f"  [copy] {src.replace(BASE,'.')}  →  {dst.replace(BASE,'.')}")

def split_sensor(src, laser_dst, accel_dst):
    """Split a txt file with AI1-06+AI1-07 columns into separate files."""
    with open(src, 'r', encoding='utf-8') as f:
        lines = f.readlines()
    header = lines[0].strip().split('\t')
    cols = {name: i for i, name in enumerate(header)}

    has_laser = 'AI1-07' in cols or 'AI1-08' in cols
    has_accel = 'AI1-06' in cols

    if has_laser and has_accel:
        # Write laser file (time + ch07 and/or ch08)
        laser_cols = ['time[s]']
        if 'AI1-07' in cols: laser_cols.append('AI1-07')
        if 'AI1-08' in cols: laser_cols.append('AI1-08')
        laser_indices = [cols[c] for c in laser_cols]
        os.makedirs(os.path.dirname(laser_dst), exist_ok=True)
        with open(laser_dst, 'w', encoding='utf-8') as f:
            f.write('\t'.join(laser_cols) + '\n')
            for line in lines[1:]:
                parts = line.strip().split('\t')
                if len(parts) >= max(laser_indices) + 1:
                    f.write('\t'.join(parts[i] for i in laser_indices) + '\n')
        print(f"  [split→laser] {os.path.basename(src)}  →  {laser_dst.replace(BASE,'.')}")

        # Write accel file (time + ch06)
        accel_cols = ['time[s]', 'AI1-06']
        accel_indices = [cols[c] for c in accel_cols]
        os.makedirs(os.path.dirname(accel_dst), exist_ok=True)
        with open(accel_dst, 'w', encoding='utf-8') as f:
            f.write('\t'.join(accel_cols) + '\n')
            for line in lines[1:]:
                parts = line.strip().split('\t')
                if len(parts) >= max(accel_indices) + 1:
                    f.write('\t'.join(parts[i] for i in accel_indices) + '\n')
        print(f"  [split→accel] {os.path.basename(src)}  →  {accel_dst.replace(BASE,'.')}")
        os.remove(src)
    elif has_laser:
        move_file(src, laser_dst)
    elif has_accel:
        move_file(src, accel_dst)
    else:
        print(f"  [WARN] unknown columns in {src}: {header}")

def move_sensor(src, date_group):
    """Route sensor txt to correct subfolder based on column headers."""
    with open(src, 'r', encoding='utf-8') as f:
        header = f.readline().strip().split('\t')
    has_laser = any(c in header for c in ['AI1-07', 'AI1-08'])
    has_accel = 'AI1-06' in header
    name = 'sensor.txt'
    if has_laser and has_accel:
        split_sensor(src,
                     p(date_group, 'laser', name),
                     p(date_group, 'accel', name))
    elif has_laser:
        move_file(src, p(date_group, 'laser', name))
    elif has_accel:
        move_file(src, p(date_group, 'accel', name))

def move_image_sessions(src_dir, dst_camera_dir):
    """Move all session-dated subfolders from src_dir into dst_camera_dir."""
    if not os.path.isdir(src_dir):
        return
    for name in os.listdir(src_dir):
        src = os.path.join(src_dir, name)
        if os.path.isdir(src):
            dst = os.path.join(dst_camera_dir, name)
            move_dir(src, dst)

def rmdir_if_empty(path):
    try:
        if os.path.isdir(path) and not os.listdir(path):
            os.rmdir(path)
            print(f"  [rmdir] {path.replace(BASE,'.')}")
    except Exception as e:
        print(f"  [rmdir-FAIL] {path}: {e}")

# ============================================================
# 4-27: merge 4.27（车间）/ + 4.27/
# ============================================================
print("\n=== 4-27 ===")
for g in ["5500-1", "5500-2", "7000-1", "9000-1"]:
    mkd("4-27", g, "camera")
    move_image_sessions(p("4.27（车间）", g), p("4-27", g, "camera"))
    txt = p("4.27", f"{g}.txt")
    if os.path.exists(txt):
        move_sensor(txt, p("4-27", g))

# 5500-3: laser only
if os.path.exists(p("4.27", "5500-3.txt")):
    move_sensor(p("4.27", "5500-3.txt"), p("4-27", "5500-3"))

# Cleanup empty dirs
for g in ["5500-1", "5500-2", "7000-1", "9000-1", "5500-3", ""]:
    rmdir_if_empty(p("4.27（车间）", g) if g else p("4.27（车间）"))
    rmdir_if_empty(p("4.27", g) if g else p("4.27"))

# ============================================================
# 4-26: merge 4.26（实验室）/ + 4-26/
# ============================================================
print("\n=== 4-26 ===")
for g in ["6000-1", "6000-2"]:
    mkd("4-26", g, "camera")
    move_image_sessions(p("4.26（实验室）", g), p("4-26", g, "camera"))
    txt = p("4-26", f"{g}.txt")
    if os.path.exists(txt):
        move_sensor(txt, p("4-26", g))

for g in ["6000-1", "6000-2", ""]:
    rmdir_if_empty(p("4.26（实验室）", g) if g else p("4.26（实验室）"))

# ============================================================
# 4-24: reorganize in-place + absorb 4.24-1/
# ============================================================
print("\n=== 4-24 ===")

# "10-200 - 2" kept as-is (rename requires admin on this system);
# we reorganize its contents in-place under the original name.
if os.path.isdir(p("4-24", "10-200 - 2")) and not os.path.isdir(p("4-24", "10-200-2")):
    os.makedirs(p("4-24", "10-200-2"), exist_ok=True)
    print("  [note] using 10-200-2 as redirect; source dir kept as '10-200 - 2'")

# Groups with both bmp images and matching txt
groups_424 = [
    ("10-200",         "10-200.txt"),
    ("10-200-2",       "10-200-2.txt"),
    ("10-200-3",   "10-200-3.txt"),
    ("15-200-1",   "15-200-1.txt"),
    ("15-200-2",   "15-200-2.txt"),
    ("15-200-3",   "15-200-3.txt"),
    ("20-300-1",   "20-300-1.txt"),
    ("500-1000-1", "500-1000-1.txt"),
]
for group, txt_name in groups_424:
    # Move bmp/* → camera/
    # Special case: "10-200 - 2" could not be renamed, use original dir name
    src_group_dir = p("4-24", group)
    if group == "10-200-2" and not os.path.isdir(src_group_dir):
        src_group_dir = p("4-24", "10-200 - 2")
    bmp_dir = os.path.join(src_group_dir, "bmp")
    if os.path.isdir(bmp_dir):
        cam_dir = mkd("4-24", group, "camera")
        for session in os.listdir(bmp_dir):
            src = os.path.join(bmp_dir, session)
            if os.path.isdir(src):
                move_dir(src, os.path.join(cam_dir, session))
        rmdir_if_empty(bmp_dir)
        # move avi alongside camera if exists
        avi_dir = os.path.join(src_group_dir, "avi")
        if os.path.isdir(avi_dir):
            move_dir(avi_dir, p("4-24", group, "camera_avi"))
    # Sensor txt
    txt = p("4-24", txt_name)
    if os.path.exists(txt):
        move_sensor(txt, p("4-24", group))

# 20-300-1 second recording
extra = p("4-24", "20-300-1（2）.txt")
if os.path.exists(extra):
    with open(extra, 'r', encoding='utf-8') as f:
        header = f.readline().strip().split('\t')
    mkd("4-24", "20-300-1", "laser")
    move_file(extra, p("4-24", "20-300-1", "laser", "sensor_2.txt"))

# 500-1000 extra displacement file
extra2 = p("4-24", "50-1000-dis-lar.txt")
if os.path.exists(extra2):
    mkd("4-24", "500-1000-1", "laser")
    move_file(extra2, p("4-24", "500-1000-1", "laser", "sensor_dis_large.txt"))

# qiaoji: camera from 4-24/qiaoji/1/, sensor from 4.24-1/QIAOJI/1.txt
qiaoji_img = p("4-24", "qiaoji", "1")
if os.path.isdir(qiaoji_img):
    cam_dir = mkd("4-24", "qiaoji", "camera")
    move_image_sessions(qiaoji_img, cam_dir)
    rmdir_if_empty(qiaoji_img)
qiaoji_txt = p("4.24-1", "QIAOJI", "1.txt")
if os.path.exists(qiaoji_txt):
    move_sensor(qiaoji_txt, p("4-24", "qiaoji"))

# 4.24-1 laser-only groups (no images)
groups_4241 = [
    ("50-1000-L",   "50-1000-L"),
    ("50-1000-S",   "50-1000-S"),
    ("62.5-1000-L", "62.5-1000-L"),
    ("62.5-1000-S", "62.5-1000-S"),
    ("75-1000-L",   "75-1000-L"),
    ("75-1000-S",   "75-1000-S"),
    ("87.5-1000-L", "87.5-1000-L"),
    ("87.5-1000-S", "87.5-1000-s"),   # lowercase s in original
    ("100-1000-L",  "100-1000-L"),
    ("100-1000-S",  "100-1000-S"),
]
for new_g, old_g in groups_4241:
    txt = p("4.24-1", old_g, "1.txt")
    if os.path.exists(txt):
        move_sensor(txt, p("4-24", new_g))
    rmdir_if_empty(p("4.24-1", old_g))

rmdir_if_empty(p("4.24-1", "QIAOJI"))
rmdir_if_empty(p("4.24-1"))

# ============================================================
# 4-25: reorganize image sessions + keep sensor subgroups
# ============================================================
print("\n=== 4-25 ===")

# Rename image session folders to fps-named groups
fps_sessions_425 = [
    ("6000",  "6000"),
    ("8000",  "8000"),
]
for group, old_dir in fps_sessions_425:
    src = p("4.25", old_dir)
    if os.path.isdir(src):
        cam_dir = mkd("4-25", group, "camera")
        move_image_sessions(src, cam_dir)
        rmdir_if_empty(src)

# The "2026-04-25 153846-1" folder is also ~8000fps
src_8000b = p("4.25", "2026-04-25 153846-1")
if os.path.isdir(src_8000b):
    cam_dir = mkd("4-25", "8000-2", "camera")
    move_dir(src_8000b, os.path.join(cam_dir, "2026-04-25 153846-1"))

# "2" folder is ~16000fps
src_16k = p("4.25", "2")
if os.path.isdir(src_16k):
    cam_dir = mkd("4-25", "16000", "camera")
    move_image_sessions(src_16k, cam_dir)
    rmdir_if_empty(src_16k)

# Sensor data: 力锤敲击 → laser, 加速度 → accel
for i in ["1", "2", "3"]:
    src = p("4.25", "力锤敲击", f"{i}.txt")
    if os.path.exists(src):
        move_file(src, p("4-25", "力锤敲击", "laser", f"{i}.txt"))
    src2 = p("4.25", "加速度", f"{i}.txt")
    if os.path.exists(src2):
        move_file(src2, p("4-25", "加速度", "accel", f"{i}.txt"))

rmdir_if_empty(p("4.25", "力锤敲击"))
rmdir_if_empty(p("4.25", "加速度"))
rmdir_if_empty(p("4.25"))

# ============================================================
# 4-23: merge 4.23-6/image/ + 4-23数据/
# Assumed mapping (verify with user): image/1→5-100, 2→5-200,
# 3→5-300, 4→10-100, 5→10-200, 6→10-300, image/10-200→10-200 (extra session)
# ============================================================
print("\n=== 4-23 ===")
mapping_423 = [
    ("5-100",  "1",     "4-23-5-100.txt"),
    ("5-200",  "2",     "4-23-5-200.txt"),
    ("5-300",  "3",     "4-23-5-300.txt"),
    ("10-100", "4",     "4-23-10-100.txt"),
    ("10-200", "5",     "4-23-10-200.txt"),
    ("10-300", "6",     "4-23-10-300.txt"),
]
for group, img_num, txt_name in mapping_423:
    cam_dir = mkd("4-23", group, "camera")
    img_src = p("4.23-6", "image", img_num)
    if os.path.isdir(img_src):
        move_image_sessions(img_src, cam_dir)
        rmdir_if_empty(img_src)
    txt = p("4-23数据", txt_name)
    if os.path.exists(txt):
        move_sensor(txt, p("4-23", group))

# image/10-200 folder → goes with 10-200 group as second camera session
img_src_10200 = p("4.23-6", "image", "10-200")
if os.path.isdir(img_src_10200):
    cam_dir = p("4-23", "10-200", "camera")
    move_image_sessions(img_src_10200, cam_dir)
    rmdir_if_empty(img_src_10200)

# Cleanup
for sub in ["1","2","3","4","5","6","10-200","image"]:
    rmdir_if_empty(p("4.23-6", "image", sub))
rmdir_if_empty(p("4.23-6", "image"))
rmdir_if_empty(p("4.23-6", "avi", "1"))
rmdir_if_empty(p("4.23-6", "avi", "2"))
rmdir_if_empty(p("4-23数据"))

print("\n=== Done. ===")
print("NOTE: Please verify the 4-23 image↔sensor mapping:")
print("  group 5-100 ← image/1, 5-200 ← image/2, 5-300 ← image/3")
print("  group 10-100 ← image/4, 10-200 ← image/5, 10-300 ← image/6")
print("If incorrect, rename the camera/ folders accordingly.")
