// Views/Collection/CardDetailView.swift
// Eeveetory — Card Detail View (view + edit + delete)

import SwiftUI

struct CardDetailView: View {
    @EnvironmentObject var store: CollectionStore
    @Environment(\.dismiss) var dismiss

    let card: CollectionCard
    @State private var showEdit   = false
    @State private var showDelete = false

    var displayCard: CollectionCard {
        store.items.first(where: { $0.id == card.id }) ?? card
    }

    var body: some View {
        let c = displayCard
        ZStack {
            Color.evBg.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Card image
                    CachedAsyncImage(url: c.image_large.isEmpty ? c.image_small : c.image_large)
                        .frame(maxWidth: .infinity)
                        .frame(height: 320)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 24)

                    // Info card
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(c.card_name)
                                    .font(.system(size: 22, weight: .black))
                                    .foregroundStyle(.white)
                                Text("\(c.set_name) · #\(c.card_number)")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.evSubtext)
                                if !c.rarity.isEmpty {
                                    RarityBadge(rarity: c.rarity)
                                }
                            }
                            Spacer()
                            if let mp = c.market_price, mp > 0 {
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("Market")
                                        .font(.system(size: 10)).foregroundStyle(Color.evSubtext)
                                    Text("$\(mp, specifier: "%.2f")")
                                        .font(.system(size: 18, weight: .black))
                                        .foregroundStyle(Color.evGreen)
                                }
                            }
                        }
                        .padding(16)

                        Divider().background(Color.evBorder)

                        // Details grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0) {
                            DetailCell(label: "Type",      value: c.type.rawValue.capitalized)
                            DetailCell(label: "Quantity",  value: "\(c.quantity)")

                            if c.type == .raw {
                                DetailCell(label: "Condition", value: "\(c.condition.rawValue) — \(c.condition.label)",
                                           color: Color(hex: c.condition.color))
                                DetailCell(label: "Foil",      value: c.foil ? "Yes ✨" : "No")
                            } else {
                                if let grader = c.grader {
                                    DetailCell(label: "Grader", value: grader.rawValue,
                                               color: Color(hex: grader.color))
                                }
                                if let grade = c.grade {
                                    DetailCell(label: "Grade", value: String(format: "%.1f", grade),
                                               color: .evPurple)
                                }
                                if let cert = c.cert_number {
                                    DetailCell(label: "Cert #", value: cert)
                                }
                                if let gl = c.grade_label {
                                    DetailCell(label: "Label", value: gl)
                                }
                            }

                            if c.cost_cents > 0 {
                                DetailCell(label: "Your Cost",
                                           value: "$\(String(format: "%.2f", Double(c.cost_cents)/100))",
                                           color: .evYellow)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 8)

                        if let notes = c.notes, !notes.isEmpty {
                            Divider().background(Color.evBorder)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Notes")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Color.evSubtext)
                                Text(notes)
                                    .font(.system(size: 14))
                                    .foregroundStyle(.white)
                            }
                            .padding(16)
                        }
                    }
                    .background(Color.evCard)
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.evBorder, lineWidth: 1))
                    .cornerRadius(14)
                    .padding(.horizontal, 16)

                    // Action buttons
                    VStack(spacing: 12) {
                        Button { showEdit = true } label: {
                            Label("Edit Card", systemImage: "pencil")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.evPurple)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Color.evPurple.opacity(0.12))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evPurple.opacity(0.4), lineWidth: 1.5))
                                .cornerRadius(12)
                        }
                        Button { showDelete = true } label: {
                            Label("Remove from Collection", systemImage: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Color.evRed)
                                .frame(maxWidth: .infinity).padding(.vertical, 14)
                                .background(Color.evRed.opacity(0.08))
                                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evRed.opacity(0.3), lineWidth: 1.5))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 16)
                    .padding(.bottom, 60)
                }
            }
        }
        .navigationTitle(displayCard.card_name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .navigationBarBackButtonHidden(false)
        .sheet(isPresented: $showEdit) {
            EditCardView(card: displayCard)
                .environmentObject(store)
        }
        .alert("Remove Card?", isPresented: $showDelete) {
            Button("Remove", role: .destructive) {
                store.removeCard(id: card.id)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will permanently remove \(displayCard.card_name) from your collection.")
        }
    }
}

struct DetailCell: View {
    let label: String
    let value: String
    var color: Color = .white
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 11)).foregroundStyle(Color.evSubtext)
            Text(value)
                .font(.system(size: 14, weight: .semibold)).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
    }
}

// ── Edit Card View ────────────────────────────────────────────────────────────

struct EditCardView: View {
    @EnvironmentObject var store: CollectionStore
    @Environment(\.dismiss) var dismiss

    let card: CollectionCard

    @State private var cardType:    CardType      = .raw
    @State private var condition:   CardCondition = .NM
    @State private var foil:        Bool          = false
    @State private var quantity:    String        = "1"
    @State private var costInput:   String        = ""
    @State private var notes:       String        = ""
    @State private var grader:      Grader        = .PSA
    @State private var gradeInput:  String        = ""
    @State private var certNumber:  String        = ""
    @State private var saving = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.evBg.ignoresSafeArea()
                AddEditCardForm(
                    cardName:   card.card_name,
                    setName:    card.set_name,
                    cardNumber: card.card_number,
                    rarity:     card.rarity,
                    imageURL:   card.image_large.isEmpty ? card.image_small : card.image_large,
                    marketPrice: card.market_price,
                    cardType:   $cardType,
                    condition:  $condition,
                    foil:       $foil,
                    quantity:   $quantity,
                    costInput:  $costInput,
                    notes:      $notes,
                    grader:     $grader,
                    gradeInput: $gradeInput,
                    certNumber: $certNumber,
                    saving:     $saving,
                    saveTitle:  "Save Changes"
                ) {
                    handleSave()
                }
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.evSubtext)
                }
            }
        }
        .onAppear { prefill() }
    }

    func prefill() {
        cardType   = card.type
        condition  = card.condition
        foil       = card.foil
        quantity   = "\(card.quantity)"
        costInput  = card.cost_cents > 0 ? String(format: "%.2f", Double(card.cost_cents)/100) : ""
        notes      = card.notes ?? ""
        grader     = card.grader ?? .PSA
        gradeInput = card.grade != nil ? String(format: "%.1f", card.grade!) : ""
        certNumber = card.cert_number ?? ""
    }

    func handleSave() {
        let qty = Int(quantity) ?? 1
        saving = true
        let costCents = costInput.isEmpty ? 0 : Int((Double(costInput) ?? 0) * 100)
        let grade: Double? = cardType == .graded ? Double(gradeInput) : nil
        var updated = card
        updated.type         = cardType
        updated.condition    = cardType == .raw ? condition : .NM
        updated.foil         = cardType == .raw ? foil : false
        updated.quantity     = max(1, qty)
        updated.cost_cents   = costCents
        updated.notes        = notes.isEmpty ? nil : notes
        updated.grader       = cardType == .graded ? grader : nil
        updated.grade        = grade
        updated.cert_number  = cardType == .graded && !certNumber.isEmpty ? certNumber : nil
        updated.grade_label  = (cardType == .graded && grade != nil) ? CollectionCard.gradeLabel(grader: grader, grade: grade!) : nil
        store.updateCard(id: card.id, with: updated)
        dismiss()
    }
}
