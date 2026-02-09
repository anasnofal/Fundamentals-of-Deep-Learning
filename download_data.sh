#!/bin/bash
#
# Downloads and sets up datasets for the Fundamentals of Deep Learning course.
#
# Datasets:
#   1. ASL (Sign Language MNIST)           -> data/asl_data/
#   2. Fruits (Fresh and Rotten)           -> data/fruits/
#   3. Presidential Doggy Door (Bo)        -> data/presidential_doggy_door/
#                                           + data/doggy_door_images/
#                                           + data/imagenet_class_index.json
#
# Usage:
#   chmod +x download_data.sh
#   ./download_data.sh
#
# Note: Kaggle API downloads require authentication. Make sure you either:
#   - Have ~/.kaggle/kaggle.json configured, OR
#   - Are logged into Kaggle in your browser (for cookie-based curl downloads)
#

set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
DATA_DIR="${PROJECT_DIR}/data"
TEMP_DIR="${PROJECT_DIR}/.tmp_downloads"

mkdir -p "${DATA_DIR}"
mkdir -p "${TEMP_DIR}"

echo "============================================="
echo " Downloading datasets for Deep Learning course"
echo " Project dir: ${PROJECT_DIR}"
echo "============================================="

# ─────────────────────────────────────────────
# 1. ASL / Sign Language MNIST
# ─────────────────────────────────────────────
# Expected by notebooks (02_asl, 03_asl_cnn, 04a_asl_augmentation):
#   data/asl_data/sign_mnist_train.csv
#   data/asl_data/sign_mnist_valid.csv

ASL_DIR="${DATA_DIR}/asl_data"

if [ -f "${ASL_DIR}/sign_mnist_train.csv" ] && [ -f "${ASL_DIR}/sign_mnist_valid.csv" ]; then
    echo ""
    echo "[ASL] Data already exists at ${ASL_DIR}. Skipping download."
else
    echo ""
    echo "[ASL] Downloading Sign Language MNIST dataset..."
    ASL_ZIP="${TEMP_DIR}/sign-language-mnist.zip"

    curl -L -o "${ASL_ZIP}" \
        https://www.kaggle.com/api/v1/datasets/download/datamunge/sign-language-mnist

    echo "[ASL] Extracting..."
    mkdir -p "${ASL_DIR}"

    # Extract to a temp folder first so we can inspect the structure
    ASL_EXTRACT="${TEMP_DIR}/asl_extract"
    rm -rf "${ASL_EXTRACT}"
    mkdir -p "${ASL_EXTRACT}"
    unzip -o -q "${ASL_ZIP}" -d "${ASL_EXTRACT}"

    # The Kaggle dataset has: sign_mnist_train/sign_mnist_train.csv and sign_mnist_test/sign_mnist_test.csv
    # Or sometimes just sign_mnist_train.csv and sign_mnist_test.csv at root level.
    # We need sign_mnist_train.csv -> data/asl_data/sign_mnist_train.csv
    #         sign_mnist_test.csv  -> data/asl_data/sign_mnist_valid.csv

    # Find the CSV files regardless of nesting
    TRAIN_CSV=$(find "${ASL_EXTRACT}" -name "sign_mnist_train.csv" -type f | head -1)
    TEST_CSV=$(find "${ASL_EXTRACT}" -name "sign_mnist_test.csv" -type f | head -1)

    if [ -z "${TRAIN_CSV}" ]; then
        echo "[ASL] ERROR: Could not find sign_mnist_train.csv in the downloaded archive."
        echo "[ASL] Contents of archive:"
        find "${ASL_EXTRACT}" -type f
        exit 1
    fi

    if [ -z "${TEST_CSV}" ]; then
        echo "[ASL] ERROR: Could not find sign_mnist_test.csv in the downloaded archive."
        echo "[ASL] Contents of archive:"
        find "${ASL_EXTRACT}" -type f
        exit 1
    fi

    cp "${TRAIN_CSV}" "${ASL_DIR}/sign_mnist_train.csv"
    cp "${TEST_CSV}" "${ASL_DIR}/sign_mnist_valid.csv"

    echo "[ASL] ✅ Done! Files placed at:"
    echo "       ${ASL_DIR}/sign_mnist_train.csv"
    echo "       ${ASL_DIR}/sign_mnist_valid.csv"

    # Cleanup
    rm -rf "${ASL_EXTRACT}" "${ASL_ZIP}"
fi

# ─────────────────────────────────────────────
# 2. Fruits (Fresh and Rotten)
# ─────────────────────────────────────────────
# Expected by notebook 07_assessment:
#   data/fruits/train/freshapples/*.png
#   data/fruits/train/freshbanana/*.png
#   data/fruits/train/freshoranges/*.png
#   data/fruits/train/rottenapples/*.png
#   data/fruits/train/rottenbanana/*.png
#   data/fruits/train/rottenoranges/*.png
#   data/fruits/valid/  (same subfolders)

FRUITS_DIR="${DATA_DIR}/fruits"

if [ -d "${FRUITS_DIR}/train" ] && [ -d "${FRUITS_DIR}/valid" ]; then
    echo ""
    echo "[FRUITS] Data already exists at ${FRUITS_DIR}. Skipping download."
else
    echo ""
    echo "[FRUITS] Downloading Fruits Fresh and Rotten dataset..."
    FRUITS_ZIP="${TEMP_DIR}/fruits-fresh-and-rotten-for-classification.zip"

    curl -L -o "${FRUITS_ZIP}" \
        https://www.kaggle.com/api/v1/datasets/download/sriramr/fruits-fresh-and-rotten-for-classification

    echo "[FRUITS] Extracting..."
    mkdir -p "${FRUITS_DIR}"

    FRUITS_EXTRACT="${TEMP_DIR}/fruits_extract"
    rm -rf "${FRUITS_EXTRACT}"
    mkdir -p "${FRUITS_EXTRACT}"
    unzip -o -q "${FRUITS_ZIP}" -d "${FRUITS_EXTRACT}"

    echo "[FRUITS] Inspecting extracted structure..."
    # The Kaggle dataset typically has structure like:
    #   dataset/train/{freshapples, freshbanana, ...}
    #   dataset/test/{freshapples, freshbanana, ...}
    # We need to map "test" -> "valid" to match the notebook code.

    # Find the train directory (could be nested under dataset/ or directly)
    TRAIN_DIR_FOUND=$(find "${FRUITS_EXTRACT}" -type d -name "train" | head -1)
    TEST_DIR_FOUND=$(find "${FRUITS_EXTRACT}" -type d -name "test" | head -1)

    if [ -z "${TRAIN_DIR_FOUND}" ]; then
        echo "[FRUITS] ERROR: Could not find 'train' directory in the downloaded archive."
        echo "[FRUITS] Contents of archive:"
        find "${FRUITS_EXTRACT}" -maxdepth 4 -type d
        exit 1
    fi

    if [ -z "${TEST_DIR_FOUND}" ]; then
        echo "[FRUITS] ERROR: Could not find 'test' directory in the downloaded archive."
        echo "[FRUITS] Contents of archive:"
        find "${FRUITS_EXTRACT}" -maxdepth 4 -type d
        exit 1
    fi

    echo "[FRUITS] Found train at: ${TRAIN_DIR_FOUND}"
    echo "[FRUITS] Found test  at: ${TEST_DIR_FOUND}"

    # Copy train -> data/fruits/train/
    cp -r "${TRAIN_DIR_FOUND}" "${FRUITS_DIR}/train"

    # Copy test -> data/fruits/valid/ (notebooks expect "valid", not "test")
    cp -r "${TEST_DIR_FOUND}" "${FRUITS_DIR}/valid"

    # The notebook expects folder names like: freshapples, freshbanana, freshoranges,
    # rottenapples, rottenbanana, rottenoranges
    # Kaggle might use different casing/naming. Let's normalize the folder names.
    for SPLIT in train valid; do
        SPLIT_DIR="${FRUITS_DIR}/${SPLIT}"
        if [ -d "${SPLIT_DIR}" ]; then
            echo "[FRUITS] Checking folder names in ${SPLIT}..."
            cd "${SPLIT_DIR}"

            # Map of possible source names -> expected target names
            # Common Kaggle names: "freshapples", "freshbanana", "freshoranges",
            #                      "rottenapples", "rottenbanana", "rottenoranges"
            # But sometimes they appear as: "fresh apples", "fresh banana", etc.
            # or "FreshApples", etc.

            for DIR in */; do
                DIR_NAME="${DIR%/}"
                # Lowercase and remove spaces/hyphens/underscores for matching
                NORMALIZED=$(echo "${DIR_NAME}" | tr '[:upper:]' '[:lower:]' | tr -d ' _-')

                if [ "${DIR_NAME}" != "${NORMALIZED}" ] && [ -d "${DIR_NAME}" ]; then
                    echo "  Renaming '${DIR_NAME}' -> '${NORMALIZED}'"
                    mv "${DIR_NAME}" "${NORMALIZED}"
                fi
            done

            cd "${PROJECT_DIR}"
        fi
    done

    echo "[FRUITS] ✅ Done! Data placed at:"
    echo "       ${FRUITS_DIR}/train/"
    echo "       ${FRUITS_DIR}/valid/"
    echo ""
    echo "[FRUITS] Folder structure:"
    ls -1 "${FRUITS_DIR}/train/" 2>/dev/null | sed 's/^/         train\//'
    ls -1 "${FRUITS_DIR}/valid/" 2>/dev/null | sed 's/^/         valid\//'

    # Cleanup
    rm -rf "${FRUITS_EXTRACT}" "${FRUITS_ZIP}"
fi

# ─────────────────────────────────────────────
# 3. Presidential Doggy Door (Bo)
# ─────────────────────────────────────────────
# Expected by notebook 05a (doggy_door):
#   data/doggy_door_images/happy_dog.jpg
#   data/doggy_door_images/brown_bear.jpg
#   data/doggy_door_images/sleepy_cat.jpg
#   data/imagenet_class_index.json
#
# Expected by notebook 05b (presidential_doggy_door):
#   data/presidential_doggy_door/train/bo/*.jpg
#   data/presidential_doggy_door/train/not_bo/*.jpg
#   data/presidential_doggy_door/valid/bo/*.jpg
#   data/presidential_doggy_door/valid/not_bo/*.jpg

DOGGY_DIR="${DATA_DIR}/presidential_doggy_door"
DOGGY_IMAGES_DIR="${DATA_DIR}/doggy_door_images"

if [ -d "${DOGGY_DIR}/train" ] && [ -d "${DOGGY_DIR}/valid" ]; then
    echo ""
    echo "[DOGGY] Data already exists at ${DOGGY_DIR}. Skipping download."
else
    echo ""
    echo "[DOGGY] Downloading Presidential Doggy Door (Bo) dataset..."
    DOGGY_ZIP="${TEMP_DIR}/perro-presidencial-bo.zip"

    curl -L -o "${DOGGY_ZIP}" \
        https://www.kaggle.com/api/v1/datasets/download/pedrodavidjuarez/perro-presidencial-bo

    echo "[DOGGY] Extracting..."
    DOGGY_EXTRACT="${TEMP_DIR}/doggy_extract"
    rm -rf "${DOGGY_EXTRACT}"
    mkdir -p "${DOGGY_EXTRACT}"
    unzip -o -q "${DOGGY_ZIP}" -d "${DOGGY_EXTRACT}"

    echo "[DOGGY] Inspecting extracted structure..."
    find "${DOGGY_EXTRACT}" -maxdepth 5 -type d | head -30

    # The dataset should contain train/ and valid/ (or test/) with bo/ and not_bo/ subfolders.
    # Look for the presidential_doggy_door structure.

    # Find train and valid directories
    TRAIN_DIR_FOUND=$(find "${DOGGY_EXTRACT}" -type d -name "train" | head -1)
    VALID_DIR_FOUND=$(find "${DOGGY_EXTRACT}" -type d -name "valid" | head -1)
    TEST_DIR_FOUND=""

    # If no valid/ found, look for test/ as fallback
    if [ -z "${VALID_DIR_FOUND}" ]; then
        TEST_DIR_FOUND=$(find "${DOGGY_EXTRACT}" -type d -name "test" | head -1)
    fi

    mkdir -p "${DOGGY_DIR}"

    if [ -n "${TRAIN_DIR_FOUND}" ]; then
        echo "[DOGGY] Found train at: ${TRAIN_DIR_FOUND}"
        cp -r "${TRAIN_DIR_FOUND}" "${DOGGY_DIR}/train"
    else
        echo "[DOGGY] WARNING: Could not find 'train' directory."
        echo "[DOGGY] Attempting to build structure from extracted files..."
        # Some datasets have all images at root level; try to find bo images
        BO_DIR=$(find "${DOGGY_EXTRACT}" -type d -name "bo" | head -1)
        NOT_BO_DIR=$(find "${DOGGY_EXTRACT}" -type d -name "not_bo" | head -1)
        if [ -n "${BO_DIR}" ] && [ -n "${NOT_BO_DIR}" ]; then
            mkdir -p "${DOGGY_DIR}/train/bo" "${DOGGY_DIR}/train/not_bo"
            mkdir -p "${DOGGY_DIR}/valid/bo" "${DOGGY_DIR}/valid/not_bo"
            # Split roughly 80/20
            count=0
            for f in "${BO_DIR}"/*.jpg "${BO_DIR}"/*.jpeg "${BO_DIR}"/*.png; do
                [ -f "$f" ] || continue
                count=$((count + 1))
                if [ $((count % 5)) -eq 0 ]; then
                    cp "$f" "${DOGGY_DIR}/valid/bo/"
                else
                    cp "$f" "${DOGGY_DIR}/train/bo/"
                fi
            done
            count=0
            for f in "${NOT_BO_DIR}"/*.jpg "${NOT_BO_DIR}"/*.jpeg "${NOT_BO_DIR}"/*.png; do
                [ -f "$f" ] || continue
                count=$((count + 1))
                if [ $((count % 5)) -eq 0 ]; then
                    cp "$f" "${DOGGY_DIR}/valid/not_bo/"
                else
                    cp "$f" "${DOGGY_DIR}/train/not_bo/"
                fi
            done
        else
            echo "[DOGGY] ERROR: Could not determine dataset structure."
            find "${DOGGY_EXTRACT}" -maxdepth 4 -type d
            exit 1
        fi
    fi

    if [ -n "${VALID_DIR_FOUND}" ] && [ ! -d "${DOGGY_DIR}/valid" ]; then
        echo "[DOGGY] Found valid at: ${VALID_DIR_FOUND}"
        cp -r "${VALID_DIR_FOUND}" "${DOGGY_DIR}/valid"
    elif [ -n "${TEST_DIR_FOUND}" ] && [ ! -d "${DOGGY_DIR}/valid" ]; then
        echo "[DOGGY] Found test at: ${TEST_DIR_FOUND} (mapping to valid/)"
        cp -r "${TEST_DIR_FOUND}" "${DOGGY_DIR}/valid"
    fi

    # Also look for doggy_door_images (happy_dog, brown_bear, sleepy_cat) for 05a
    DOGGY_IMGS_FOUND=$(find "${DOGGY_EXTRACT}" -type d -name "doggy_door_images" | head -1)
    if [ -n "${DOGGY_IMGS_FOUND}" ]; then
        echo "[DOGGY] Found doggy_door_images at: ${DOGGY_IMGS_FOUND}"
        mkdir -p "${DOGGY_IMAGES_DIR}"
        cp -r "${DOGGY_IMGS_FOUND}"/* "${DOGGY_IMAGES_DIR}/"
    fi

    # Also look for imagenet_class_index.json for 05a
    IMAGENET_JSON=$(find "${DOGGY_EXTRACT}" -name "imagenet_class_index.json" -type f | head -1)
    if [ -n "${IMAGENET_JSON}" ]; then
        echo "[DOGGY] Found imagenet_class_index.json"
        cp "${IMAGENET_JSON}" "${DATA_DIR}/imagenet_class_index.json"
    fi

    echo "[DOGGY] ✅ Done! Data placed at:"
    echo "       ${DOGGY_DIR}/train/"
    echo "       ${DOGGY_DIR}/valid/"
    [ -d "${DOGGY_IMAGES_DIR}" ] && echo "       ${DOGGY_IMAGES_DIR}/"
    [ -f "${DATA_DIR}/imagenet_class_index.json" ] && echo "       ${DATA_DIR}/imagenet_class_index.json"
    echo ""
    echo "[DOGGY] Folder structure:"
    ls -1 "${DOGGY_DIR}/train/" 2>/dev/null | sed 's/^/         train\//'
    ls -1 "${DOGGY_DIR}/valid/" 2>/dev/null | sed 's/^/         valid\//'

    # Cleanup
    rm -rf "${DOGGY_EXTRACT}" "${DOGGY_ZIP}"
fi

# ── 3b. Ensure doggy_door_images & imagenet_class_index.json exist for 05a ──
# If the Kaggle dataset didn't include these, download them separately.

if [ ! -f "${DATA_DIR}/imagenet_class_index.json" ]; then
    echo ""
    echo "[05a] Downloading imagenet_class_index.json..."
    curl -L -o "${DATA_DIR}/imagenet_class_index.json" \
        "https://storage.googleapis.com/download.tensorflow.org/data/imagenet_class_index.json" 2>/dev/null \
    || curl -L -o "${DATA_DIR}/imagenet_class_index.json" \
        "https://raw.githubusercontent.com/raghakot/keras-vis/master/resources/imagenet_class_index.json"
    echo "[05a] ✅ imagenet_class_index.json saved."
fi

if [ ! -d "${DOGGY_IMAGES_DIR}" ] || [ ! -f "${DOGGY_IMAGES_DIR}/happy_dog.jpg" ]; then
    echo ""
    echo "[05a] Setting up doggy_door_images from presidential dataset..."
    mkdir -p "${DOGGY_IMAGES_DIR}"

    # Use a Bo image as happy_dog if available
    if [ ! -f "${DOGGY_IMAGES_DIR}/happy_dog.jpg" ]; then
        BO_IMG=$(find "${DOGGY_DIR}/train/bo" -name "*.jpg" -type f 2>/dev/null | head -1)
        if [ -n "${BO_IMG}" ]; then
            cp "${BO_IMG}" "${DOGGY_IMAGES_DIR}/happy_dog.jpg"
            echo "  Created happy_dog.jpg from Bo dataset"
        fi
    fi

    # Use a not_bo image as sleepy_cat if available
    if [ ! -f "${DOGGY_IMAGES_DIR}/sleepy_cat.jpg" ]; then
        NOT_BO_IMG=$(find "${DOGGY_DIR}" -path "*/not_bo/*.jpg" -type f 2>/dev/null | head -1)
        if [ -n "${NOT_BO_IMG}" ]; then
            cp "${NOT_BO_IMG}" "${DOGGY_IMAGES_DIR}/sleepy_cat.jpg"
            echo "  Created sleepy_cat.jpg from not_bo dataset"
        fi
    fi

    # brown_bear - try to find or leave a note
    if [ ! -f "${DOGGY_IMAGES_DIR}/brown_bear.jpg" ]; then
        BEAR_IMG=$(find "${DOGGY_DIR}" -iname "*bear*" -type f 2>/dev/null | head -1)
        if [ -n "${BEAR_IMG}" ]; then
            cp "${BEAR_IMG}" "${DOGGY_IMAGES_DIR}/brown_bear.jpg"
            echo "  Created brown_bear.jpg from dataset"
        else
            echo "  ⚠️  brown_bear.jpg not found in dataset."
            echo "     Please manually add an image to: ${DOGGY_IMAGES_DIR}/brown_bear.jpg"
        fi
    fi
fi

# ─────────────────────────────────────────────
# Cleanup temp directory
# ─────────────────────────────────────────────
rm -rf "${TEMP_DIR}"

echo ""
echo "============================================="
echo " All datasets ready!"
echo ""
echo " ASL data:           ${ASL_DIR}/"
echo " Fruits data:        ${FRUITS_DIR}/"
echo " Doggy door data:    ${DOGGY_DIR}/"
echo " Doggy door images:  ${DOGGY_IMAGES_DIR}/"
echo "============================================="
