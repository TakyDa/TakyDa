#!/usr/bin/env python3
"""
Professional Document Scanner & Optimizer using OpenCV and Python.

Performs:
1. Automatic document contour detection and 4-point Perspective Transform (deskewing & flattening).
2. Shadow removal and illumination normalization (flat, uniform white background).
3. Crisp binarization (adaptive thresholding) and grayscale enhancement optimized for printing.
4. Export to 'scan_for_print.pdf' and 'ready_to_print.png'.
"""

import os
import sys
import argparse
from typing import Optional, Tuple, List
import cv2
import numpy as np
from PIL import Image


def order_points(pts: np.ndarray) -> np.ndarray:
    """
    Orders 4 points in top-left, top-right, bottom-right, bottom-left order.
    """
    rect = np.zeros((4, 2), dtype="float32")

    s = pts.sum(axis=1)
    rect[0] = pts[np.argmin(s)]
    rect[2] = pts[np.argmax(s)]

    diff = np.diff(pts, axis=1)
    rect[1] = pts[np.argmin(diff)]
    rect[3] = pts[np.argmax(diff)]

    return rect


def four_point_transform(image: np.ndarray, pts: np.ndarray) -> np.ndarray:
    """
    Extracts the document region from the image using perspective transform.
    """
    rect = order_points(pts)
    (tl, tr, br, bl) = rect

    # Calculate width of the transformed image
    width_a = np.sqrt(((br[0] - bl[0]) ** 2) + ((br[1] - bl[1]) ** 2))
    width_b = np.sqrt(((tr[0] - tl[0]) ** 2) + ((tr[1] - tl[1]) ** 2))
    max_width = max(int(width_a), int(width_b))

    # Calculate height of the transformed image
    height_a = np.sqrt(((tr[0] - br[0]) ** 2) + ((tr[1] - br[1]) ** 2))
    height_b = np.sqrt(((tl[0] - bl[0]) ** 2) + ((tl[1] - bl[1]) ** 2))
    max_height = max(int(height_a), int(height_b))

    if max_width < 10 or max_height < 10:
        return image

    dst = np.array([
        [0, 0],
        [max_width - 1, 0],
        [max_width - 1, max_height - 1],
        [0, max_height - 1]
    ], dtype="float32")

    m = cv2.getPerspectiveTransform(rect, dst)
    warped = cv2.warpPerspective(
        image, m, (max_width, max_height),
        flags=cv2.INTER_CUBIC,
        borderMode=cv2.BORDER_REPLICATE
    )

    return warped


def find_document_contour(image: np.ndarray) -> np.ndarray:
    """
    Automatically detects the quad coordinates of the document in the image.
    Uses multi-threshold Canny edge detection, morphology, and color-space segmentation.
    """
    orig_h, orig_w = image.shape[:2]
    target_dim = 1000.0
    scale = target_dim / max(orig_h, orig_w)
    resized = cv2.resize(
        image,
        (int(orig_w * scale), int(orig_h * scale)),
        interpolation=cv2.INTER_AREA
    )
    rh, rw = resized.shape[:2]
    total_area = float(rw * rh)
    gray = cv2.cvtColor(resized, cv2.COLOR_BGR2GRAY)

    candidates: List[Tuple[float, np.ndarray]] = []

    # 1. Edge-based contour search
    for blur_k in [(5, 5), (7, 7)]:
        blurred = cv2.GaussianBlur(gray, blur_k, 0)
        for t1, t2 in [(20, 80), (30, 100), (50, 150), (75, 200)]:
            edges = cv2.Canny(blurred, t1, t2)
            for k_size in [3, 5, 7]:
                k = cv2.getStructuringElement(cv2.MORPH_RECT, (k_size, k_size))
                closed = cv2.morphologyEx(edges, cv2.MORPH_CLOSE, k, iterations=2)
                cnts, _ = cv2.findContours(closed, cv2.RETR_LIST, cv2.CHAIN_APPROX_SIMPLE)
                for c in cnts:
                    area = cv2.contourArea(c)
                    if 0.15 * total_area < area < 0.98 * total_area:
                        peri = cv2.arcLength(c, True)
                        for eps in [0.015, 0.02, 0.025, 0.03, 0.04]:
                            approx = cv2.approxPolyDP(c, eps * peri, True)
                            if len(approx) == 4 and cv2.isContourConvex(approx):
                                candidates.append((area, approx.reshape(4, 2)))

    # 2. Threshold-based contour search (Otsu & Adaptive)
    for method in ['otsu', 'adaptive']:
        if method == 'otsu':
            _, thresh = cv2.threshold(
                cv2.GaussianBlur(gray, (5, 5), 0), 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU
            )
            thresh_list = [thresh, 255 - thresh]
        else:
            thresh1 = cv2.adaptiveThreshold(
                gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 51, 10
            )
            thresh2 = cv2.adaptiveThreshold(
                gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY_INV, 51, 10
            )
            thresh_list = [thresh1, thresh2]

        for t in thresh_list:
            k = cv2.getStructuringElement(cv2.MORPH_RECT, (7, 7))
            t_clean = cv2.morphologyEx(t, cv2.MORPH_CLOSE, k, iterations=2)
            cnts, _ = cv2.findContours(t_clean, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
            for c in cnts:
                area = cv2.contourArea(c)
                if 0.15 * total_area < area < 0.98 * total_area:
                    peri = cv2.arcLength(c, True)
                    for eps in [0.015, 0.02, 0.025, 0.03, 0.04]:
                        approx = cv2.approxPolyDP(c, eps * peri, True)
                        if len(approx) == 4 and cv2.isContourConvex(approx):
                            candidates.append((area, approx.reshape(4, 2)))

    if candidates:
        candidates = sorted(candidates, key=lambda x: x[0], reverse=True)
        best_area, best_quad = candidates[0]
        return (best_quad / scale).astype("float32")

    # Fallback to entire image rect
    return np.array([
        [0, 0],
        [orig_w - 1, 0],
        [orig_w - 1, orig_h - 1],
        [0, orig_h - 1]
    ], dtype="float32")


def remove_shadows_and_normalize(image_or_gray: np.ndarray) -> np.ndarray:
    """
    Removes lighting gradients, uneven illumination, and shadows.
    Uses large-kernel Gaussian background estimation and division normalization.
    """
    if len(image_or_gray.shape) == 3:
        # Check if blue channel is better (for blue certificates/stamps) or convert to gray
        b, g, r = cv2.split(image_or_gray)
        # Blue channel generally gives high text-to-paper contrast on blue/cyan security paper
        if np.mean(b) > np.mean(r) + 10:
            gray = b
        else:
            gray = cv2.cvtColor(image_or_gray, cv2.COLOR_BGR2GRAY)
    else:
        gray = image_or_gray

    h, w = gray.shape[:2]
    # Dynamically select background kernel size based on image resolution
    kernel_size = max(51, int(min(h, w) / 25))
    if kernel_size % 2 == 0:
        kernel_size += 1

    # Background model
    bg = cv2.GaussianBlur(gray, (kernel_size, kernel_size), 0)

    # Illumination division normalization: (gray / bg) * 255
    norm = np.clip((gray.astype(np.float32) / (bg.astype(np.float32) + 1e-5)) * 255.0, 0, 255).astype(np.uint8)

    return norm


def binarize_document(normalized_gray: np.ndarray, block_size: Optional[int] = None, c_offset: int = 12) -> np.ndarray:
    """
    Converts normalized grayscale image into clean pure black & white binary scan.
    Sharpens text strokes, thresholds with adaptive Gaussian, and filters isolated speckle noise.
    """
    h, w = normalized_gray.shape[:2]
    if block_size is None:
        block_size = max(25, int(min(h, w) / 40))
        if block_size % 2 == 0:
            block_size += 1

    # Unsharp masking to crisp up text edges
    gaussian = cv2.GaussianBlur(normalized_gray, (0, 0), 2.0)
    sharpened = cv2.addWeighted(normalized_gray, 1.4, gaussian, -0.4, 0)

    # Adaptive Gaussian thresholding
    binary = cv2.adaptiveThreshold(
        sharpened,
        255,
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
        cv2.THRESH_BINARY,
        block_size,
        c_offset
    )

    # Clean up isolated salt-and-pepper noise specks (< 3-4 px)
    nb_components, output, stats, _ = cv2.connectedComponentsWithStats(255 - binary, connectivity=8)
    sizes = stats[1:, -1]
    clean_binary = np.full(binary.shape, 255, dtype=np.uint8)
    for i in range(len(sizes)):
        if sizes[i] >= 3:
            clean_binary[output == i + 1] = 0

    return clean_binary


def process_document(
    image_path: str,
    output_png: Optional[str] = "ready_to_print.png",
    output_pdf: Optional[str] = "scan_for_print.pdf",
    rotate: int = 0,
    c_offset: int = 12
) -> Tuple[np.ndarray, np.ndarray]:
    """
    Full document processing pipeline:
    1. Read input image.
    2. Auto-detect document quad contour and apply 4-point perspective warp.
    3. Apply optional rotation (0, 90, 180, 270).
    4. Remove shadows and normalize lighting.
    5. Perform adaptive binarization to produce pure white background and crisp black text.
    6. Save outputs as PNG and PDF (300 DPI ready for printing).
    """
    image = cv2.imread(image_path)
    if image is None:
        raise ValueError(f"Could not load image from '{image_path}'")

    # Step 1: Detect document contour and deskew
    quad = find_document_contour(image)
    warped = four_point_transform(image, quad)

    # Step 2: Rotation if requested
    if rotate == 90:
        warped = cv2.rotate(warped, cv2.ROTATE_90_CLOCKWISE)
    elif rotate == 180:
        warped = cv2.rotate(warped, cv2.ROTATE_180)
    elif rotate == 270:
        warped = cv2.rotate(warped, cv2.ROTATE_90_COUNTERCLOCKWISE)

    # Step 3: Illumination normalization & shadow removal
    norm = remove_shadows_and_normalize(warped)

    # Step 4: Binarization (Thresholding)
    binary = binarize_document(norm, c_offset=c_offset)

    # Step 5: Save files
    if output_png:
        cv2.imwrite(output_png, binary)
        print(f"✓ Saved printable image: {output_png}")

    if output_pdf:
        pil_img = Image.fromarray(binary)
        pil_img.save(output_pdf, "PDF", resolution=300.0)
        print(f"✓ Saved printable PDF: {output_pdf}")

    return warped, binary


def main():
    parser = argparse.ArgumentParser(
        description="Transform document photos into high quality printable scans using OpenCV"
    )
    parser.add_argument("input_image", help="Path to input photo/document")
    parser.add_argument("--png", default="ready_to_print.png", help="Output PNG path (default: ready_to_print.png)")
    parser.add_argument("--pdf", default="scan_for_print.pdf", help="Output PDF path (default: scan_for_print.pdf)")
    parser.add_argument("--rotate", type=int, choices=[0, 90, 180, 270], default=0, help="Rotate image (0, 90, 180, 270)")
    parser.add_argument("--c-offset", type=int, default=12, help="Threshold offset constant (default: 12)")

    args = parser.parse_args()

    process_document(
        args.input_image,
        output_png=args.png,
        output_pdf=args.pdf,
        rotate=args.rotate,
        c_offset=args.c_offset
    )


if __name__ == "__main__":
    main()
