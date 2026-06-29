// MARK: - CategoryManageView.swift
// Full CRUD for timer categories

import SwiftUI

struct CategoryManageView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var categories: [Category] = []
    @State private var showEditSheet = false
    @State private var editingCategory: Category?

    var body: some View {
        NavigationStack {
            List {
                ForEach(categories) { category in
                    HStack {
                        Circle()
                            .fill(category.swiftUIColor)
                            .frame(width: 30, height: 30)

                        VStack(alignment: .leading) {
                            Text(category.name)
                                .fontWeight(.semibold)
                            Text("\(category.durationMinutes) 分钟")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .swipeActions(edge: .trailing) {
                        Button {
                            editingCategory = category
                            showEditSheet = true
                        } label: {
                            Label("编辑", systemImage: "pencil")
                        }
                        .tint(.blue)

                        Button(role: .destructive) {
                            DatabaseService.shared.deleteCategory(category.id)
                            loadCategories()
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
            .navigationTitle("分类管理")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        editingCategory = nil
                        showEditSheet = true
                    } label: {
                        Label("添加", systemImage: "plus")
                    }
                }
            }
            .onAppear(perform: loadCategories)
            .sheet(isPresented: $showEditSheet) {
                CategoryEditSheet(category: editingCategory) {
                    loadCategories()
                    dismiss()
                }
            }
        }
    }

    private func loadCategories() {
        categories = DatabaseService.shared.getAllCategories()
        categories.sort { a, b in
            let rankA = categorySortRank(color: a.color)
            let rankB = categorySortRank(color: b.color)
            if rankA != rankB { return rankA < rankB }
            if a.durationMinutes != b.durationMinutes { return a.durationMinutes < b.durationMinutes }
            return a.createdTime < b.createdTime
        }
    }
}

// MARK: - CategoryEditSheet

struct CategoryEditSheet: View {
    let existingCategory: Category?
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var durationMinutes: Int = 25
    @State private var selectedColor: String = "#2196F3"

    init(category: Category? = nil, onSave: @escaping () -> Void) {
        self.existingCategory = category
        self.onSave = onSave
        if let category = category {
            _name = State(initialValue: category.name)
            _durationMinutes = State(initialValue: category.durationMinutes)
            _selectedColor = State(initialValue: category.color)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("分类信息") {
                    TextField("名称", text: $name)
                    Stepper("时长: \(durationMinutes) 分钟", value: $durationMinutes, in: 1...1440)
                }

                Section("颜色") {
                    ColorGrid(selectedColor: $selectedColor)
                }
            }
            .navigationTitle(existingCategory != nil ? "编辑分类" : "添加分类")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { saveCategory() }
                        .disabled(name.isEmpty)
                }
            }
        }
    }

    private func saveCategory() {
        if let existing = existingCategory {
            var updated = existing
            updated.name = name
            updated.durationMinutes = durationMinutes
            updated.color = selectedColor
            DatabaseService.shared.updateCategory(updated)
        } else {
            // Check duplicate
            if DatabaseService.shared.categoryExists(name) {
                return // Show alert in real app
            }
            let category = Category(name: name, durationMinutes: durationMinutes, color: selectedColor)
            DatabaseService.shared.insertCategory(category)
        }
        onSave()
    }
}

// MARK: - Color Grid Picker

struct ColorGrid: View {
    @Binding var selectedColor: String

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.flexible()), GridItem(.flexible()),
                GridItem(.flexible()), GridItem(.flexible())
            ], spacing: 12) {
                ForEach(ColorConstants.presetColors, id: \.self) { color in
                    Circle()
                        .fill(Color(hex: color)!)
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .stroke(selectedColor == color ? .white : .clear, lineWidth: 3)
                                .background(
                                    Circle()
                                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                )
                        )
                        .onTapGesture {
                            withAnimation(.spring()) {
                                selectedColor = color
                            }
                        }
                }
            }
            .padding()
        }
    }
}
