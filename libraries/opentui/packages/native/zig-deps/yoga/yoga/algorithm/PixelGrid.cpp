/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */

#include <yoga/Yoga.h>

#include <yoga/algorithm/PixelGrid.h>
#include <yoga/numeric/Comparison.h>

#include <cmath>
#ifdef OT_YOGA_TEST_ALLOCATOR
#include <cstdio>
#include <cstdlib>
#include <tuple>
#include <vector>
#endif

namespace facebook::yoga {

namespace {

double roundValueToPixelGridDouble(
    const double value,
    const double pointScaleFactor,
    const bool forceCeil,
    const bool forceFloor) {
#ifdef OT_YOGA_TEST_ALLOCATOR
  ++testPixelGridRoundCount;
#endif
  double scaledValue = value * pointScaleFactor;
  // We want to calculate `fractional` such that `floor(scaledValue) =
  // scaledValue
  // - fractional`.
  //
  // `copysign(x - trunc(x), x)` is bit-identical to `fmod(x, 1.0)` for every
  // double (including -0.0, infinities and NaN) but avoids the libm `fmod`
  // loop, which is slow on some platforms (e.g. Android's bionic). This
  // function runs six times per node on every layout pass.
  double fractional =
      std::copysign(scaledValue - std::trunc(scaledValue), scaledValue);
  if (fractional < 0) {
    // This branch is for handling negative numbers for `value`.
    //
    // Regarding `floor` and `ceil`. Note that for a number x, `floor(x) <= x <=
    // ceil(x)` even for negative numbers. Here are a couple of examples:
    //   - x =  2.2: floor( 2.2) =  2, ceil( 2.2) =  3
    //   - x = -2.2: floor(-2.2) = -3, ceil(-2.2) = -2
    //
    // Regarding `fmodf`. For fractional negative numbers, `fmodf` returns a
    // negative number. For example, `fmodf(-2.2) = -0.2`. However, we want
    // `fractional` to be the number such that subtracting it from `value` will
    // give us `floor(value)`. In the case of negative numbers, adding 1 to
    // `fmodf(value)` gives us this. Let's continue the example from above:
    //   - fractional = fmodf(-2.2) = -0.2
    //   - Add 1 to the fraction: fractional2 = fractional + 1 = -0.2 + 1 = 0.8
    //   - Finding the `floor`: -2.2 - fractional2 = -2.2 - 0.8 = -3
    ++fractional;
  }
  if (yoga::inexactEquals(fractional, 0)) {
    // First we check if the value is already rounded
    scaledValue = scaledValue - fractional;
  } else if (yoga::inexactEquals(fractional, 1.0)) {
    scaledValue = scaledValue - fractional + 1.0;
  } else if (forceCeil) {
    // Next we check if we need to use forced rounding
    scaledValue = scaledValue - fractional + 1.0;
  } else if (forceFloor) {
    scaledValue = scaledValue - fractional;
  } else {
    // Finally we just round the value
    scaledValue = scaledValue - fractional +
        (!std::isnan(fractional) &&
                 (fractional > 0.5 || yoga::inexactEquals(fractional, 0.5))
             ? 1.0
             : 0.0);
  }
  return (std::isnan(scaledValue) || std::isnan(pointScaleFactor))
      ? YGUndefined
      : scaledValue / pointScaleFactor;
}

#ifdef OT_YOGA_TEST_ALLOCATOR
// OpenTUI: makes the next pass round every node, for the check below.
thread_local bool testRoundAll = false;

void saveSubtree(
    yoga::Node* node,
    std::vector<std::tuple<yoga::Node*, LayoutResults, bool>>& saved) {
  saved.emplace_back(node, node->getLayout(), node->getHasNewLayout());
  for (yoga::Node* child : node->getChildren()) {
    if (child->getOwner() == node) {
      saveSubtree(child, saved);
    }
  }
}

bool sameValue(float a, float b) {
  return a == b || (std::isnan(a) && std::isnan(b));
}

// OpenTUI: aborts unless a full pass over a skipped subtree writes back the
// values it holds, then restores the subtree as the full pass found it. A
// display: contents node's own box is not checked: a measure-only pass zeroes
// it without a flag, and only a non-finite origin rounds zeros to other values.
// The scene has no display: contents nodes.
void checkSkippedSubtree(
    yoga::Node* node,
    double absoluteLeft,
    double absoluteTop) {
  std::vector<std::tuple<yoga::Node*, LayoutResults, bool>> saved;
  saveSubtree(node, saved);
  const uint32_t rounds = testPixelGridRoundCount;
  const uint32_t nodes = testPixelGridNodeCount;
  testRoundAll = true;
  roundLayoutResultsToPixelGrid(node, absoluteLeft, absoluteTop);
  testRoundAll = false;
  testPixelGridRoundCount = rounds;
  testPixelGridNodeCount = nodes;
  for (auto& [savedNode, layout, hasNewLayout] : saved) {
    const auto& rounded = savedNode->getLayout();
    if (savedNode->style().display() != Display::Contents &&
        !(sameValue(
              rounded.position(PhysicalEdge::Left),
              layout.position(PhysicalEdge::Left)) &&
          sameValue(
              rounded.position(PhysicalEdge::Top),
              layout.position(PhysicalEdge::Top)) &&
          sameValue(
              rounded.dimension(Dimension::Width),
              layout.dimension(Dimension::Width)) &&
          sameValue(
              rounded.dimension(Dimension::Height),
              layout.dimension(Dimension::Height)))) {
      std::fprintf(stderr, "Yoga: a skipped subtree rounds differently\n");
      std::abort();
    }
    savedNode->setLayout(layout);
    savedNode->setHasNewLayout(hasNewLayout);
  }
}
#endif

} // namespace

float roundValueToPixelGrid(
    const double value,
    const double pointScaleFactor,
    const bool forceCeil,
    const bool forceFloor) {
  return static_cast<float>(roundValueToPixelGridDouble(
      value, pointScaleFactor, forceCeil, forceFloor));
}

void roundLayoutResultsToPixelGrid(
    yoga::Node* const node,
    const double absoluteLeft,
    const double absoluteTop) {
  const auto pointScaleFactor =
      static_cast<double>(node->getConfig()->getPointScaleFactor());

  // OpenTUI: opted-in configs round from the unrounded layout, which a subtree
  // skipped by a cache hit still holds.
  const auto& layout = node->getLayout();
  const bool absoluteEdges =
      node->getConfig()->roundsPositionsFromAbsoluteEdges();
  const double nodeLeft = absoluteEdges
      ? layout.rawPosition(PhysicalEdge::Left)
      : layout.position(PhysicalEdge::Left);
  const double nodeTop = absoluteEdges ? layout.rawPosition(PhysicalEdge::Top)
                                       : layout.position(PhysicalEdge::Top);

  const double nodeWidth = absoluteEdges ? layout.rawDimension(Dimension::Width)
                                         : layout.dimension(Dimension::Width);
  const double nodeHeight = absoluteEdges
      ? layout.rawDimension(Dimension::Height)
      : layout.dimension(Dimension::Height);

  const double absoluteNodeLeft = absoluteLeft + nodeLeft;
  const double absoluteNodeTop = absoluteTop + nodeTop;

  const double absoluteNodeRight = absoluteNodeLeft + nodeWidth;
  const double absoluteNodeBottom = absoluteNodeTop + nodeHeight;

  if (pointScaleFactor != 0.0) {
    // If a node has a custom measure function we never want to round down its
    // size as this could lead to unwanted text truncation.
    const bool textRounding = node->getNodeType() == NodeType::Text;

    // OpenTUI: rounding the relative position on its own can put a child's
    // rounded edge one point outside its parent's, because the width below is
    // rounded from absolute edges. Opted-in configs take both from those edges.
    node->getLayout().setPosition(
        PhysicalEdge::Left,
        absoluteEdges
            ? roundValueToPixelGrid(
                  absoluteNodeLeft, pointScaleFactor, false, textRounding) -
                roundValueToPixelGrid(
                    absoluteLeft, pointScaleFactor, false, false)
            : roundValueToPixelGrid(
                  nodeLeft, pointScaleFactor, false, textRounding));

    node->getLayout().setPosition(
        PhysicalEdge::Top,
        absoluteEdges
            ? roundValueToPixelGrid(
                  absoluteNodeTop, pointScaleFactor, false, textRounding) -
                roundValueToPixelGrid(absoluteTop, pointScaleFactor, false, false)
            : roundValueToPixelGrid(
                  nodeTop, pointScaleFactor, false, textRounding));

    // We multiply dimension by scale factor and if the result is close to the
    // whole number, we don't have any fraction To verify if the result is close
    // to whole number we want to check both floor and ceil numbers

    const double scaledNodeWidth = nodeWidth * pointScaleFactor;
    const bool hasFractionalWidth =
        !yoga::inexactEquals(round(scaledNodeWidth), scaledNodeWidth);

    const double scaledNodeHeight = nodeHeight * pointScaleFactor;
    const bool hasFractionalHeight =
        !yoga::inexactEquals(round(scaledNodeHeight), scaledNodeHeight);

    node->getLayout().setDimension(
        Dimension::Width,
        textRounding && !hasFractionalWidth
            ? static_cast<float>(round(scaledNodeWidth) / pointScaleFactor)
            : static_cast<float>(
                  roundValueToPixelGridDouble(
                      absoluteNodeRight,
                      pointScaleFactor,
                      textRounding,
                      false) -
                  roundValueToPixelGridDouble(
                      absoluteNodeLeft,
                      pointScaleFactor,
                      false,
                      textRounding)));

    node->getLayout().setDimension(
        Dimension::Height,
        textRounding && !hasFractionalHeight
            ? static_cast<float>(round(scaledNodeHeight) / pointScaleFactor)
            : static_cast<float>(
                  roundValueToPixelGridDouble(
                      absoluteNodeBottom,
                      pointScaleFactor,
                      textRounding,
                      false) -
                  roundValueToPixelGridDouble(
                      absoluteNodeTop, pointScaleFactor, false, textRounding)));
  }

  // OpenTUI: opted-in configs clear the flag of each node they round, and round
  // a child again only if the solve laid it out or this node's unrounded origin
  // moved. Rounding is a function of the two, so a skipped subtree already
  // holds what this pass would write; test builds check that. Clearing flags
  // turns off upstream's zero-out skip for display: none subtrees (see
  // zeroOutLayoutRecursively): each layout of their parent zeroes and rounds
  // them again, which costs less than the skip's compare.
  bool roundAll = true;
  if (absoluteEdges) {
    node->setHasNewLayout(false);
    auto& origin = node->getLayout().roundedOrigin;
    roundAll = origin[0] != absoluteNodeLeft || origin[1] != absoluteNodeTop;
    origin = {{absoluteNodeLeft, absoluteNodeTop}};
#ifdef OT_YOGA_TEST_ALLOCATOR
    ++testPixelGridNodeCount;
    roundAll = roundAll || testRoundAll;
#endif
  }
  for (yoga::Node* child : node->getChildren()) {
    if (child->getOwner() != node) {
      continue;
    }
    if (!roundAll && !child->getHasNewLayout()) {
#ifdef OT_YOGA_TEST_ALLOCATOR
      checkSkippedSubtree(child, absoluteNodeLeft, absoluteNodeTop);
#endif
      continue;
    }
    roundLayoutResultsToPixelGrid(child, absoluteNodeLeft, absoluteNodeTop);
  }
}

} // namespace facebook::yoga
