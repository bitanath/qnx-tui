/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */

#pragma once

#include <yoga/algorithm/SizingMode.h>
#include <yoga/config/Config.h>
#include <yoga/node/CachedMeasurement.h>
#include <yoga/numeric/Comparison.h>

namespace facebook::yoga {

// OpenTUI: with absolute-edge rounding, sizes match only exactly: at a size
// within 1e-4 of another, a subtree can round differently and a measured text
// can wrap at another cell.
inline bool sizesMatch(float a, float b, const yoga::Config* config) {
  if (!config->roundsPositionsFromAbsoluteEdges()) {
    return yoga::inexactEquals(a, b);
  }
  return a == b || (yoga::isUndefined(a) && yoga::isUndefined(b));
}

bool canUseCachedMeasurement(
    SizingMode widthMode,
    float availableWidth,
    SizingMode heightMode,
    float availableHeight,
    SizingMode lastWidthMode,
    float lastAvailableWidth,
    SizingMode lastHeightMode,
    float lastAvailableHeight,
    float lastComputedWidth,
    float lastComputedHeight,
    float marginRow,
    float marginColumn,
    const yoga::Config* config);

// OpenTUI: see Node::heightCapOnlyClamps().
bool canUseMeasurementForLargerHeightCap(
    SizingMode widthMode,
    float availableWidth,
    SizingMode heightMode,
    float availableHeight,
    const CachedMeasurement& cached,
    float marginColumn);

} // namespace facebook::yoga
