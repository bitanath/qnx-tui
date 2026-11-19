/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * This source code is licensed under the MIT license found in the
 * LICENSE file in the root directory of this source tree.
 */

#pragma once

#include <array>
#include <cstdint>
#include <cstdio>
#include <memory>
#include <type_traits>
#include <utility>
#include <vector>

#include <yoga/Yoga.h>
#include <yoga/OTAllocator.h>
#include <yoga/algorithm/SizingMode.h>
#include <yoga/node/LayoutableChildren.h>

#include <yoga/config/Config.h>
#include <yoga/enums/Dimension.h>
#include <yoga/enums/Direction.h>
#include <yoga/enums/Edge.h>
#include <yoga/enums/Errata.h>
#include <yoga/enums/MeasureMode.h>
#include <yoga/enums/NodeType.h>
#include <yoga/enums/PhysicalEdge.h>
#include <yoga/node/LayoutResults.h>
#include <yoga/style/Style.h>

// Tag struct used to form the opaque YGNodeRef for the public C API
struct YGNode {};

namespace facebook::yoga {

// OpenTUI: a list box's stored row results (calculateListLayout). A slot is one
// pass key: slot 0 is the layout pass, slots 1-3 measure passes.
struct ListSlot {
  float innerWidth = 0;
  float ownerWidth = 0;
  float lineCross = 0;
  uint32_t configVersion = 0;
  SizingMode widthMode = SizingMode::MaxContent;
  Direction direction = Direction::Inherit;
  uint64_t stamp = 0;
};

// One row's results in one slot: main size plus margin, the size its place
// adds, and its cross size with margins.
struct ListRowResult {
  float outerMain = 0;
  float placeSize = 0;
  float cross = 0;
  uint64_t stamp = 0;
};

// Index-aligned with the list's children. Epochs are unique, so another row at
// this index never matches.
struct ListRowEntry {
  uint64_t epoch = 0;
  uint32_t generation = 0;
  uint64_t visited = 0;
  std::array<ListRowResult, 4> results{};
  // The layout slot's main position before placement, and the offset added.
  float baseTop = 0;
  float offset = 0;
};

struct ListState {
  std::array<ListSlot, 4> slots{};
  uint32_t nextMeasureSlot = 0;
  // The pass that uses the entries, or 0 when the last pass did not.
  uint64_t pass = 0;
  ot::Vector<ListRowEntry> entries;

  void resetSlots() {
    for (auto& slot : slots) {
      slot.stamp = 0;
    }
  }
};

// A copy starts empty, so a cloned list node lays out its rows from scratch.
struct ListStateHolder {
  std::unique_ptr<ListState> state;
  ListStateHolder() = default;
  ListStateHolder(const ListStateHolder&) noexcept {}
  ListStateHolder& operator=(const ListStateHolder&) noexcept {
    state.reset();
    return *this;
  }
  ListStateHolder(ListStateHolder&&) noexcept = default;
  ListStateHolder& operator=(ListStateHolder&&) noexcept = default;
};

class YG_EXPORT Node : public ::YGNode {
 public:
  using LayoutableChildren = yoga::LayoutableChildren<Node>;
  Node();
  explicit Node(const Config* config);

  Node(Node&& node) noexcept;

  // Does not expose true value semantics, as children are not cloned eagerly.
  // Should we remove this?
  Node(const Node& node) = default;

  // assignment means potential leaks of existing children, or alternatively
  // freeing unowned memory, double free, or freeing stack memory.
  Node& operator=(const Node&) = delete;

  // Getters
  void* getContext() const {
    return context_;
  }

  bool alwaysFormsContainingBlock() const {
    return alwaysFormsContainingBlock_;
  }

  bool getHasNewLayout() const {
    return hasNewLayout_;
  }

  NodeType getNodeType() const {
    return nodeType_;
  }

  bool hasMeasureFunc() const noexcept {
    return measureFunc_ != nullptr;
  }

  // OpenTUI: the measure function uses an "at most" height only to clamp its
  // result, so a larger cap cannot change a result below the old cap.
  bool heightCapOnlyClamps() const {
    return heightCapOnlyClamps_;
  }

  void setHeightCapOnlyClamps(bool heightCapOnlyClamps) {
    heightCapOnlyClamps_ = heightCapOnlyClamps;
  }

  // OpenTUI: lays out the in-flow children as a list (calculateListLayout).
  bool listLayout() const {
    return listLayout_;
  }

  // The bit is set after the allocation, so a failure leaves the node in flex.
  void setListLayout(bool listLayout) {
    if (listLayout_ != listLayout) {
      listState_.state = listLayout ? ot::makeUnique<ListState>() : nullptr;
      listLayout_ = listLayout;
      markDirtyAndPropagate();
    }
  }

  ListState* listState() const {
    return listState_.state.get();
  }

  // A list's own style is an input of every row's results.
  void resetListSlots() {
    if (listState_.state) {
      listState_.state->resetSlots();
    }
  }

  YGSize measure(
      float availableWidth,
      MeasureMode widthMode,
      float availableHeight,
      MeasureMode heightMode);

  bool hasMinContentMeasureFunc() const noexcept {
    return minContentMeasureFunc_ != nullptr;
  }

  YGSize measureMinContent(
      float availableWidth,
      MeasureMode widthMode,
      float availableHeight,
      MeasureMode heightMode);

  FloatOptional getMinContentWidth() const noexcept {
    return minContentWidth_;
  }

  FloatOptional getMinContentHeight() const noexcept {
    return minContentHeight_;
  }

  bool hasBaselineFunc() const noexcept {
    return baselineFunc_ != nullptr;
  }

  float baseline(float width, float height) const;

  float dimensionWithMargin(FlexDirection axis, float widthSize);

  bool isLayoutDimensionDefined(FlexDirection axis);

  /**
   * Whether the node has a "definite length" along the given axis.
   * https://www.w3.org/TR/css-sizing-3/#definite
   */
  inline bool hasDefiniteLength(Dimension dimension, float ownerSize) {
    auto usedValue = getProcessedDimension(dimension).resolve(ownerSize);
    return usedValue.isDefined() && usedValue.unwrap() >= 0.0f;
  }

  bool hasErrata(Errata errata) const {
    return config_->hasErrata(errata);
  }

  bool hasContentsChildren() const {
    return contentsChildrenCount_ != 0;
  }

  YGDirtiedFunc getDirtiedFunc() const {
    return dirtiedFunc_;
  }

  // For Performance reasons passing as reference.
  Style& style() {
    return style_;
  }

  const Style& style() const {
    return style_;
  }

  // For Performance reasons passing as reference.
  LayoutResults& getLayout() {
    return layout_;
  }

  const LayoutResults& getLayout() const {
    return layout_;
  }

  size_t getLineIndex() const {
    return lineIndex_;
  }

  bool isReferenceBaseline() const {
    return isReferenceBaseline_;
  }

  // returns the Node that owns this Node. An owner is used to identify
  // the YogaTree that a Node belongs to. This method will return the parent
  // of the Node when a Node only belongs to one YogaTree or nullptr when
  // the Node is shared between two or more YogaTrees.
  Node* getOwner() const {
    return owner_;
  }

  const ot::Vector<Node*>& getChildren() const {
    return children_;
  }

  Node* getChild(size_t index) const {
    return children_.at(index);
  }

  size_t getChildCount() const {
    return children_.size();
  }

#ifdef OT_YOGA_TEST_ALLOCATOR
  size_t contentsChildCountForTest() const {
    return contentsChildrenCount_;
  }
#endif

  LayoutableChildren getLayoutChildren() const {
    return LayoutableChildren(this);
  }

  size_t getLayoutChildCount() const {
    if (contentsChildrenCount_ == 0) {
      return children_.size();
    } else {
      size_t count = 0;
      for (auto iter = getLayoutChildren().begin();
           iter != getLayoutChildren().end();
           iter++) {
        count++;
      }
      return count;
    }
  }

  const Config* getConfig() const {
    return config_;
  }

  bool isDirty() const {
    return isDirty_;
  }

  Style::SizeLength getProcessedDimension(Dimension dimension) const {
    return processedDimensions_[static_cast<size_t>(dimension)];
  }

  FloatOptional getResolvedDimension(
      Direction direction,
      Dimension dimension,
      float referenceLength,
      float ownerWidth) const {
    FloatOptional value =
        getProcessedDimension(dimension).resolve(referenceLength);
    if (style_.boxSizing() == BoxSizing::BorderBox) {
      return value;
    }

    FloatOptional dimensionPaddingAndBorder =
        FloatOptional{style_.computePaddingAndBorderForDimension(
            direction, dimension, ownerWidth)};

    return value +
        (dimensionPaddingAndBorder.isDefined() ? dimensionPaddingAndBorder
                                               : FloatOptional{0.0});
  }

  // Setters

  void setContext(void* context) {
    context_ = context;
  }

  void setAlwaysFormsContainingBlock(bool alwaysFormsContainingBlock) {
    alwaysFormsContainingBlock_ = alwaysFormsContainingBlock;
  }

  void setHasNewLayout(bool hasNewLayout) {
    hasNewLayout_ = hasNewLayout;
  }

  void setNodeType(NodeType nodeType) {
    nodeType_ = nodeType;
  }

  void setMeasureFunc(YGMeasureFunc measureFunc);

  void setMinContentMeasureFunc(YGMinContentMeasureFunc minContentMeasureFunc) {
    minContentMeasureFunc_ = minContentMeasureFunc;
  }

  void setMinContentWidth(FloatOptional minContentWidth) noexcept {
    minContentWidth_ = minContentWidth;
  }

  void setMinContentHeight(FloatOptional minContentHeight) noexcept {
    minContentHeight_ = minContentHeight;
  }

  void setBaselineFunc(YGBaselineFunc baseLineFunc) {
    baselineFunc_ = baseLineFunc;
  }

  void setDirtiedFunc(YGDirtiedFunc dirtiedFunc) {
    dirtiedFunc_ = dirtiedFunc;
  }

  void setStyle(const Style& style) {
    style_ = style;
    resetListSlots();
  }

  template <typename Update>
  void updateStyle(Update&& update) {
    static_assert(std::is_nothrow_move_assignable_v<Style>);
    auto next = style_;
    update(next);
    style_ = std::move(next);
    resetListSlots();
    markDirtyAndPropagate();
  }

  void setLayout(const LayoutResults& layout) {
    layout_ = layout;
  }

  void setLineIndex(size_t lineIndex) {
    lineIndex_ = lineIndex;
  }

  void setIsReferenceBaseline(bool isReferenceBaseline) {
    isReferenceBaseline_ = isReferenceBaseline;
  }

  void setOwner(Node* owner) {
    owner_ = owner;
  }

  // TODO: rvalue override for setChildren

  void setConfig(Config* config);

  void setDirty(bool isDirty);
  void setChildren(const ot::Vector<Node*>& children);
  void setLayoutLastOwnerDirection(Direction direction);
  void setLayoutComputedFlexBasis(FloatOptional computedFlexBasis);
  void setLayoutComputedFlexBasisGeneration(
      uint32_t computedFlexBasisGeneration);
  void setLayoutMeasuredDimension(float measuredDimension, Dimension dimension);
  void setLayoutHadOverflow(bool hadOverflow);
  void setLayoutDimension(float lengthValue, Dimension dimension);
  void setLayoutDirection(Direction direction);
  void setLayoutMargin(float margin, PhysicalEdge edge);
  void setLayoutBorder(float border, PhysicalEdge edge);
  void setLayoutPadding(float padding, PhysicalEdge edge);
  void setLayoutPosition(float position, PhysicalEdge edge);
  void setPosition(Direction direction, float ownerWidth, float ownerHeight);

  // Other methods
  Style::SizeLength processFlexBasis() const;
  FloatOptional resolveFlexBasis(
      Direction direction,
      FlexDirection flexDirection,
      float referenceLength,
      float ownerWidth) const;
  void processDimensions();
  Direction resolveDirection(Direction ownerDirection);
  void clearChildren();
  /// Replaces the occurrences of oldChild with newChild
  void replaceChild(Node* oldChild, Node* newChild);
  void replaceChild(Node* child, size_t index);
  void insertChild(Node* child, size_t index);
  void prepareChildInsertion() {
    children_.push_back(nullptr);
    children_.pop_back();
  }
  /// Removes the first occurrence of child
  bool removeChild(Node* child);
  void removeChild(size_t index);

  void cloneChildrenIfNeeded();
  void cloneChildIfNeeded(size_t index);
  void cloneContentsChildrenIfNeeded();
  void markDirtyAndPropagate();
  void markDirtyWithoutCallback() noexcept {
    isDirty_ = true;
    layout_.computedFlexBasis = FloatOptional{};
  }
  float resolveFlexGrow() const;
  float resolveFlexShrink() const;
  bool isNodeFlexible();
  void reset();

  float relativePosition(
      FlexDirection axis,
      Direction direction,
      float axisSize) const;

 private:
  // Used to allow resetting the node
  Node& operator=(Node&&) noexcept = default;

  void useWebDefaults() {
    style_.setFlexDirection(FlexDirection::Row);
    style_.setAlignContent(Align::Stretch);
  }

  bool hasNewLayout_ : 1 = true;
  bool isReferenceBaseline_ : 1 = false;
  bool isDirty_ : 1 = true;
  bool alwaysFormsContainingBlock_ : 1 = false;
  bool heightCapOnlyClamps_ : 1 = false;
  bool listLayout_ : 1 = false;
  NodeType nodeType_ : bitCount<NodeType>() = NodeType::Default;
  void* context_ = nullptr;
  YGMeasureFunc measureFunc_ = nullptr;
  YGMinContentMeasureFunc minContentMeasureFunc_ = nullptr;
  FloatOptional minContentWidth_{};
  FloatOptional minContentHeight_{};
  YGBaselineFunc baselineFunc_ = nullptr;
  YGDirtiedFunc dirtiedFunc_ = nullptr;
  Style style_;
  LayoutResults layout_;
  size_t lineIndex_ = 0;
  size_t contentsChildrenCount_ = 0;
  Node* owner_ = nullptr;
  ot::Vector<Node*> children_;
  const Config* config_;
  std::array<Style::SizeLength, 2> processedDimensions_{
      {StyleSizeLength::undefined(), StyleSizeLength::undefined()}};
  ListStateHolder listState_;
};

inline Node* resolveRef(const YGNodeRef ref) {
  return static_cast<Node*>(ref);
}

inline const Node* resolveRef(const YGNodeConstRef ref) {
  return static_cast<const Node*>(ref);
}

} // namespace facebook::yoga
