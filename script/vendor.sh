#!/usr/bin/env bash
# Refresh the pinned, header-only dependencies used by the native extension.

set -euo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
vendor_dir="$script_dir/../vendor"
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

stage="$work_dir/vendor"
mkdir -p "$stage/licenses"

clone() {
    git -c advice.detachedHead=false clone --depth 1 --branch "$2" "$1" "$work_dir/$3"
}

vendor_headers() {
    local name=$1
    clone "https://github.com/$2.git" "$3" "$name"
    cp -R "$work_dir/$name/include/$name" "$stage/"
    cp "$work_dir/$name/LICENSE" "$stage/licenses/$name.txt"
}

vendor_headers umappp libscran/umappp "${UMAPPP_VERSION:-v3.3.2}"
vendor_headers aarand LTLA/aarand v1.1.0
vendor_headers subpar LTLA/subpar v0.5.2
vendor_headers sanisizer LTLA/sanisizer v0.3.0
vendor_headers irlba libscran/irlba v3.1.0
vendor_headers knncolle knncolle/knncolle v3.1.2
vendor_headers knncolle_annoy knncolle/knncolle_annoy v0.3.0
vendor_headers knncolle_kmknn knncolle/knncolle_kmknn v0.2.1
vendor_headers kmeans libscran/kmeans v4.0.7

clone https://github.com/spotify/annoy.git v1.17.3 annoy
mkdir -p "$stage/annoy"
cp "$work_dir/annoy/src/"{annoylib.h,kissrandom.h,mman.h} "$stage/annoy/"
cp "$work_dir/annoy/LICENSE" "$stage/licenses/annoy.txt"

clone https://gitlab.com/libeigen/eigen.git 5.0.1 Eigen
cp -R "$work_dir/Eigen/Eigen" "$stage/"
mkdir -p "$stage/licenses/Eigen"
cp "$work_dir/Eigen"/COPYING.* "$stage/licenses/Eigen/"

# Replace the tracked headers after staging all downloads. Keep vendor/bundle.
mkdir -p "$vendor_dir"
for path in "$stage"/*; do
    rm -rf -- "$vendor_dir/${path##*/}"
    mv -- "$path" "$vendor_dir/"
done
rm -rf -- "$vendor_dir/hnswlib" "$vendor_dir/powerit"
