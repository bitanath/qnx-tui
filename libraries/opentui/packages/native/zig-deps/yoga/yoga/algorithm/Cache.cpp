/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */

#include <yoga/algorithm/Cache.h>
#include <yoga/algorithm/PixelGrid.h>
#include <yoga/numeric/Comparison.h>

namespace facebook::yoga {

static inline bool sizeIsExactAndMatchesOldMeasuredSize(
    SizingMode sizeMode,
    float size,
    float lastComputedSize,
    const yoga::Config* config) {
  return sizeMode == SizingMode::StretchFit &&
      sizesMatch(size, lastComputedSize, config);
}

static inline bool oldSizeIsMaxContentAndStillFits(
    SizingMode sizeMode,
    float size,
    SizingMode lastSizeMode,
    float lastComputedSize,
    const yoga::Config* config) {
  return sizeMode == SizingMode::FitContent &&
      lastSizeMode == SizingMode::MaxContent &&
      (size >= lastComputedSize || sizesMatch(size, lastComputedSize, config));
}

static inline bool newSizeIsStricterAndStillValid(
    SizingMode sizeMode,
    float size,
    SizingMode lastSizeMode,
    float lastSize,
    float lastComputedSize,
    const yoga::Config* config) {
  return lastSizeMode == SizingMode::FitContent &&
      sizeMode == SizingMode::FitContent && yoga::isDefined(lastSize) &&
      yoga::isDefined(size) && yoga::isDefined(lastComputedSize) &&
      lastSize > size &&
      (lastComputedSize <= size || sizesMatch(size, lastComputedSize, config));
}

bool canUseCachedMeasurement(
    const SizingMode widthMode,
    const float availableWidth,
    const SizingMode heightMode,
    const float availableHeight,
    const SizingMode lastWidthMode,
    const float lastAvailableWidth,
    const SizingMode lastHeightMode,
    const float lastAvailableHeight,
    const float lastComputedWidth,
    const float lastComputedHeight,
    const float marginRow,
    const float marginColumn,
    const yoga::Config* const config) {
  if ((yoga::isDefined(lastComputedHeight) && lastComputedHeight < 0) ||
      ((yoga::isDefined(lastComputedWidth)) && lastComputedWidth < 0)) {
    return false;
  }

  const float pointScaleFactor = config->getPointScaleFactor();

  // OpenTUI: with absolute-edge rounding, a subtree laid out for one
  // fractional size can round differently at another that rounds the same.
  bool useRoundedComparison = config != nullptr && pointScaleFactor != 0 &&
      !config->roundsPositionsFromAbsoluteEdges();
  bool hasSameWidthSpec = false;
  if (lastWidthMode == widthMode) {
    const float effectiveWidth = useRoundedComparison
        ? roundValueToPixelGrid(availableWidth, pointScaleFactor, false, false)
        : availableWidth;
    const float effectiveLastWidth = useRoundedComparison
        ? roundValueToPixelGrid(
              lastAvailableWidth, pointScaleFactor, false, false)
        : lastAvailableWidth;
    hasSameWidthSpec = sizesMatch(effectiveLastWidth, effectiveWidth, config);
  }

  // OpenTUI: the stricter rule compares sizes without the margin on both
  // sides (facebook/yoga#1965). Only a positive margin comes off the old size:
  // upstream's rule is already valid for a negative margin. Entries for a
  // percent margin match only at the same owner width (facebook/yoga#2042).
  const bool widthIsCompatible =
      hasSameWidthSpec ||
      sizeIsExactAndMatchesOldMeasuredSize(
          widthMode, availableWidth - marginRow, lastComputedWidth, config) ||
      oldSizeIsMaxContentAndStillFits(
          widthMode,
          availableWidth - marginRow,
          lastWidthMode,
          lastComputedWidth,
          config) ||
      newSizeIsStricterAndStillValid(
          widthMode,
          availableWidth - marginRow,
          lastWidthMode,
          lastAvailableWidth - std::max(marginRow, 0.0f),
          lastComputedWidth,
          config);

  if (!widthIsCompatible) {
    return false;
  }

  bool hasSameHeightSpec = false;
  if (lastHeightMode == heightMode) {
    const float effectiveHeight = useRoundedComparison
        ? roundValueToPixelGrid(availableHeight, pointScaleFactor, false, false)
        : availableHeight;
    const float effectiveLastHeight = useRoundedComparison
        ? roundValueToPixelGrid(
              lastAvailableHeight, pointScaleFactor, false, false)
        : lastAvailableHeight;
    hasSameHeightSpec = sizesMatch(effectiveLastHeight, effectiveHeight, config);
  }

  const bool heightIsCompatible = hasSameHeightSpec ||
      sizeIsExactAndMatchesOldMeasuredSize(
                                      heightMode,
                                      availableHeight - marginColumn,
                                      lastComputedHeight,
                                      config) ||
      oldSizeIsMaxContentAndStillFits(heightMode,
                                      availableHeight - marginColumn,
                                      lastHeightMode,
                                      lastComputedHeight,
                                      config) ||
      newSizeIsStricterAndStillValid(heightMode,
                                     availableHeight - marginColumn,
                                     lastHeightMode,
                                     lastAvailableHeight - std::max(marginColumn, 0.0f),
                                     lastComputedHeight,
                                     config);

  return heightIsCompatible;
}

bool canUseMeasurementForLargerHeightCap(
    const SizingMode widthMode,
    const float availableWidth,
    const SizingMode heightMode,
    const float availableHeight,
    const CachedMeasurement& cached,
    const float marginColumn) {
  // The cached size is below the old cap, so the cap did not clamp it. NaN
  // fails every comparison.
  const float lastSize = cached.availableHeight - marginColumn;
  return cached.widthSizingMode == widthMode &&
      cached.availableWidth == availableWidth &&
      cached.heightSizingMode == SizingMode::FitContent &&
      heightMode == SizingMode::FitContent &&
      availableHeight - marginColumn > lastSize &&
      cached.computedHeight < lastSize &&
      !yoga::inexactEquals(cached.computedHeight, lastSize);
}

} // namespace facebook::yoga
