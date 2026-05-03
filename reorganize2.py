#!/usr/bin/env python3
"""
Reorganize thin-wall experiment data.

Phase 1: Merge same-date folders → 4-21 … 4-27
Phase 2: Within each date, separate  images/ and sensors/

Target structure:
  4-XX/
    images/
      <experiment>/camera|avi|image/...
    sensors/
      <experiment>/laser|accel/...
    code/
      *.m
"""
import os, shutil

BASE = r"F:\Thin-wall modal analysis_20260430"

IMAGE_DIRS  = {'camera', 'camera_avi', 'avi', 'bmp', 'image'}
SENSOR_DIRS = {'laser', 'accel'}
CODE_DIRS   = {'code'}
IMAGE_EXTS  = {'.bmp', '.avi', '.json'}
SENSOR_EXTS = {'.txt'}
CODE_EXTS   = {'.m'}

def p(*parts):
    return os.path.join(BASE, *parts)

def mkd(*parts):
    d = p(*parts)
    os.makedirs(d, exist_ok=True)
    return d

def mv(src, dst):
    """Move src -> dst; auto-rename dst if it already exists."""
    if not os.path.exists(src):
        print(f"  [SKIP-missing] {src.replace(BASE, '.')}")
        return
    if os.path.exists(dst):
        # Resolve conflict by appending _1, _2, …
        base, ext = os.path.splitext(dst)
        i = 1
        while os.path.exists(f"{base}_{i}{ext}"):
            i += 1
        dst = f"{base}_{i}{ext}"
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.move(src, dst)
    print(f"  mv  .{src[len(BASE):]}  →  .{dst[len(BASE):]}")

def rmempty(path):
    """Remove directory if empty (silently)."""
    try:
        if os.path.isdir(path) and not os.listdir(path):
            os.rmdir(path)
    except Exception:
        pass

def dir_has_images(path):
    """True if directory tree contains any image-extension file."""
    for _, _, files in os.walk(path):
        for f in files:
            if os.path.splitext(f)[1].lower() in IMAGE_EXTS:
                return True
    return False

def dir_has_sensors(path):
    """True if directory tree contains any sensor-extension file."""
    for _, _, files in os.walk(path):
        for f in files:
            if os.path.splitext(f)[1].lower() in SENSOR_EXTS:
                return True
    return False

# ============================================================
# PHASE 1: MERGE SAME-DATE FOLDERS
# ============================================================
print("\n=== Phase 1: Merge same-date folders ===\n")

# --- April 21 ---
print("[4-21]")
mkd("4-21")
# 4.21gaosu  →  4-21/gaosu
if os.path.isdir(p("4.21gaosu")):
    mv(p("4.21gaosu"), p("4-21", "gaosu"))
# 4.21实验/free|xiangjibiaoding|zhuangjia  →  4-21/  (empty dirs, will be cleaned)
for sub in ["free", "xiangjibiaoding", "zhuangjia"]:
    src = p("4.21实验", sub)
    if os.path.isdir(src):
        mv(src, p("4-21", sub))

# --- April 22 ---
print("\n[4-22]")
mkd("4-22")
if os.path.isdir(p("4.22 test")):
    for item in sorted(os.listdir(p("4.22 test"))):
        mv(p("4.22 test", item), p("4-22", item))
    rmempty(p("4.22 test"))

# --- April 23 ---
print("\n[4-23]")
for src_name in ["4.23", "4.23-6"]:
    if os.path.isdir(p(src_name)):
        mv(p(src_name), p("4-23", src_name))

# --- April 24 ---
print("\n[4-24]")
# 4.24-1 contains only .m code files
if os.path.isdir(p("4.24-1")):
    mkd("4-24", "code")
    for item in sorted(os.listdir(p("4.24-1"))):
        mv(p("4.24-1", item), p("4-24", "code", item))
    rmempty(p("4.24-1"))

# --- April 25 ---
print("\n[4-25]")
# 4.21实验/4.25  (April-25 images stored in 4.21实验 folder)
if os.path.isdir(p("4.21实验", "4.25")):
    mv(p("4.21实验", "4.25"), p("4-25", "from_4.21实验"))

# --- April 27 ---
print("\n[4-27]")
# 4.21实验/5500-2  (April-27 images stored in 4.21实验 folder)
if os.path.isdir(p("4.21实验", "5500-2")):
    mv(p("4.21实验", "5500-2"), p("4-27", "5500-2_extra"))

# Clean up 4.21实验 if now empty
rmempty(p("4.21实验"))

# ============================================================
# PHASE 2: SEPARATE images/ AND sensors/ WITHIN EACH DATE
# ============================================================
print("\n\n=== Phase 2: Separate images and sensors ===\n")

def process_experiment(date_folder, exp_name, exp_path):
    """
    Inspect an experiment subfolder and route its children to
    images/<exp>/ or sensors/<exp>/.
    If the folder has NO type subfolders and is pure images or
    pure sensors, move the entire folder wholesale.
    """
    children = [c for c in os.listdir(exp_path)] if os.path.isdir(exp_path) else []
    if not children:
        rmempty(exp_path)
        return

    # Check whether any recognised type-named subfolder exists
    has_typed = any(
        os.path.isdir(os.path.join(exp_path, c)) and
        c.lower() in (IMAGE_DIRS | SENSOR_DIRS | CODE_DIRS)
        for c in children
    )

    if not has_typed:
        # No named type subfolders — classify the whole folder wholesale
        if dir_has_images(exp_path):
            mv(exp_path, p(date_folder, 'images', exp_name))
        elif dir_has_sensors(exp_path):
            mv(exp_path, p(date_folder, 'sensors', exp_name))
        else:
            rmempty(exp_path)
        return

    # Has typed subfolders — split children individually
    for child in list(os.listdir(exp_path)):
        child_path = os.path.join(exp_path, child)
        child_lower = child.lower()

        # ---- Files ----
        if os.path.isfile(child_path):
            ext = os.path.splitext(child)[1].lower()
            if ext in IMAGE_EXTS:
                mv(child_path, p(date_folder, 'images', exp_name, child))
            elif ext in SENSOR_EXTS:
                mv(child_path, p(date_folder, 'sensors', exp_name, child))
            elif ext in CODE_EXTS:
                mv(child_path, p(date_folder, 'code', child))
            continue

        # ---- Directories ----
        if child_lower in IMAGE_DIRS:
            mv(child_path, p(date_folder, 'images', exp_name, child))
        elif child_lower in SENSOR_DIRS:
            mv(child_path, p(date_folder, 'sensors', exp_name, child))
        elif child_lower in CODE_DIRS:
            mv(child_path, p(date_folder, 'code', exp_name, child))
        elif dir_has_images(child_path):
            # Unnamed dir that turns out to be image data
            # (e.g. test/, numbered session folders)
            mv(child_path, p(date_folder, 'images', exp_name, child))
        elif dir_has_sensors(child_path):
            mv(child_path, p(date_folder, 'sensors', exp_name, child))
        else:
            rmempty(child_path)
            if os.path.isdir(child_path):
                print(f"  [SKIP-unknown] ./{os.path.relpath(child_path, BASE)}")

    rmempty(exp_path)


def reorganize_date(date_folder):
    date_path = p(date_folder)
    if not os.path.isdir(date_path):
        return
    print(f"\n[{date_folder}]")

    for item in sorted(os.listdir(date_path)):
        # Already-created output folders
        if item in ('images', 'sensors', 'code'):
            continue

        item_path = os.path.join(date_path, item)

        # ---- Files directly in date folder ----
        if os.path.isfile(item_path):
            ext = os.path.splitext(item)[1].lower()
            if ext in IMAGE_EXTS:
                mv(item_path, p(date_folder, 'images', item))
            elif ext in SENSOR_EXTS:
                mv(item_path, p(date_folder, 'sensors', item))
            elif ext in CODE_EXTS:
                mv(item_path, p(date_folder, 'code', item))
            continue

        # ---- Directories ----
        item_lower = item.lower()
        if item_lower in IMAGE_DIRS:
            mv(item_path, p(date_folder, 'images', item))
        elif item_lower in SENSOR_DIRS:
            mv(item_path, p(date_folder, 'sensors', item))
        elif item_lower in CODE_DIRS:
            pass  # already correctly placed, skip
        else:
            # Treat as an experiment subfolder
            process_experiment(date_folder, item, item_path)

    # Remove leftover empty dirs (e.g., empty placeholder dirs from Phase 1)
    for item in os.listdir(date_path):
        if item not in ('images', 'sensors', 'code'):
            rmempty(os.path.join(date_path, item))


for date in ['4-21', '4-22', '4-23', '4-24', '4-25', '4-26', '4-27']:
    reorganize_date(date)

print("\n=== Done ===")
print("\nExpected structure:")
print("  4-XX/images/<experiment>/camera|avi|image/...")
print("  4-XX/sensors/<experiment>/laser|accel/...")
print("  4-XX/code/*.m")
