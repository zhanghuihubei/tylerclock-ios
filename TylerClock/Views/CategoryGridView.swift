// MARK: - CategoryGridView.swift
// 3-column grid of circular category icons

import SwiftUI

struct CategoryGridView: View {
    let categories: [Category]
    let activeCategoryId: Int64?
    let focusedCategoryId: Int64?
    @Binding var longPressingCategoryId: Int64?
    @Binding longPressProgress: Double

    let onCategoryLongPress: (Category) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(categories, id: \.id) { category in
                    CategoryItemView(
                        category: category,
                        isActive: category.id == activeCategoryId,
                        isFocused: category.id == focusedCategoryId,
                        isLongPressing: category.id == longPressingCategoryId,
                        progress: longPressingCategoryId == category.id ? longPressProgress : 0.0,
                        onTap: {
                            // Tap shows hint
                        },
                        onLongPress: {
                            longPressingCategoryId = category.id
                            onCategoryLongPress(category)
                        },
                        onLongPressCancelled: {
                            longPressingCategoryId = nil
                        }
                    )
                    .overlay(
                        CircularProgressOverlay(
                            progress: longPressingCategoryId == category.id ? longPressProgress : 0.0,
                            color: category.color
                        )
                    )
                }
            }
            .padding()
        }
    }
}
