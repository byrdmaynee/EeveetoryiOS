// Views/Scan/AddCardView.swift
// Eeveetory — Add Card to Collection Screen (shared form for both add and edit)

import SwiftUI

// ── Shared form component used by both AddCardView and EditCardView ────────────

struct AddEditCardForm: View {
    // Card metadata (read-only)
    let cardName:    String
    let setName:     String
    let cardNumber:  String
    let rarity:      String
    let imageURL:    String
    let marketPrice: Double?

    // Form state
    @Binding var cardType:    CardType
    @Binding var condition:   CardCondition
    @Binding var foil:        Bool
    @Binding var quantity:    String
    @Binding var costInput:   String
    @Binding var notes:       String
    @Binding var grader:      Grader
    @Binding var gradeInput:  String
    @Binding var certNumber:  String
    @Binding var saving:      Bool

    let saveTitle: String
    let onSave: () -> Void

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {

                // Card preview
                HStack(spacing: 14) {
                    CachedAsyncImage(url: imageURL)
                        .frame(width: 90, height: 125)
                        .cornerRadius(8)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(cardName).font(.system(size: 16, weight: .black)).foregroundStyle(.white)
                        Text("\(setName) · #\(cardNumber)")
                            .font(.system(size: 12)).foregroundStyle(Color.evSubtext)
                        if !rarity.isEmpty { RarityBadge(rarity: rarity) }
                        if let mp = marketPrice, mp > 0 {
                            Text("Market: $\(mp, specifier: "%.2f")")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Color.evGreen)
                        }
                    }
                    Spacer()
                }
                .padding(12)
                .background(Color.evCard)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.evBorder, lineWidth: 1))
                .cornerRadius(14)
                .padding(.bottom, 20)

                // Card type toggle
                SectionLabel(text: "Card Type")
                    .padding(.bottom, 10)
                HStack(spacing: 10) {
                    ForEach(CardType.allCases, id: \.self) { t in
                        Button { cardType = t } label: {
                            Text(t == .raw ? "🃏 Raw" : "🏆 Graded")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(cardType == t ? Color.evPurple : Color.evSubtext)
                                .frame(maxWidth: .infinity).padding(.vertical, 12)
                                .background(cardType == t ? Color.evPurple.opacity(0.15) : Color.evCard)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(cardType == t ? Color.evPurple : Color.evBorder, lineWidth: 1.5))
                                .cornerRadius(10)
                        }
                    }
                }
                .padding(.bottom, 18)

                if cardType == .raw {
                    // Condition
                    SectionLabel(text: "Condition").padding(.bottom, 10)
                    WrappingHStack(spacing: 8) {
                        ForEach(CardCondition.allCases, id: \.self) { c in
                            Button { condition = c } label: {
                                Text(c.rawValue)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(condition == c ? Color(hex: c.color) : Color.evSubtext)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(condition == c ? Color(hex: c.color).opacity(0.2) : Color.evCard)
                                    .overlay(RoundedRectangle(cornerRadius: 8)
                                        .stroke(condition == c ? Color(hex: c.color) : Color.evBorder, lineWidth: 1.5))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    Text(condition.label)
                        .font(.system(size: 11)).foregroundStyle(Color.evSubtext)
                        .padding(.top, 6).padding(.bottom, 14)

                    // Foil toggle
                    Button { foil.toggle() } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(foil ? Color.evPurple : Color.evBorder, lineWidth: 1.5)
                                    .frame(width: 22, height: 22)
                                    .background(foil ? Color.evPurple.opacity(0.3) : Color.evCard)
                                    .cornerRadius(6)
                                if foil {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 12, weight: .black))
                                        .foregroundStyle(Color.evPurple)
                                }
                            }
                            Text("Foil / Holo card")
                                .font(.system(size: 14)).foregroundStyle(.white)
                        }
                    }
                    .padding(.bottom, 18)

                } else {
                    // Grading company
                    SectionLabel(text: "Grading Company").padding(.bottom, 10)
                    WrappingHStack(spacing: 8) {
                        ForEach(Grader.allCases, id: \.self) { g in
                            Button { grader = g } label: {
                                Text(g.rawValue)
                                    .font(.system(size: 13, weight: .black))
                                    .foregroundStyle(grader == g ? Color(hex: g.color) : Color.evSubtext)
                                    .padding(.horizontal, 14).padding(.vertical, 8)
                                    .background(grader == g ? Color(hex: g.color).opacity(0.2) : Color.evCard)
                                    .overlay(RoundedRectangle(cornerRadius: 8)
                                        .stroke(grader == g ? Color(hex: g.color) : Color.evBorder, lineWidth: 1.5))
                                    .cornerRadius(8)
                            }
                        }
                    }
                    .padding(.bottom, 14)

                    SectionLabel(text: "Grade").padding(.bottom, 10)
                    EVTextField(placeholder: "e.g. 9.5 or 10", text: $gradeInput, keyboardType: .decimalPad)
                    if let g = Double(gradeInput) {
                        Text(CollectionCard.gradeLabel(grader: grader, grade: g))
                            .font(.system(size: 12)).foregroundStyle(Color.evPurple)
                            .padding(.top, 4)
                    }
                    SectionLabel(text: "Cert Number (optional)").padding(.top, 18).padding(.bottom, 10)
                    EVTextField(placeholder: "Slab serial / cert number", text: $certNumber, keyboardType: .numberPad)
                }

                // Quantity
                SectionLabel(text: "Quantity").padding(.top, 18).padding(.bottom, 10)
                HStack(spacing: 12) {
                    Button { quantity = "\(max(1, (Int(quantity) ?? 1) - 1))" } label: {
                        Text("−")
                            .font(.system(size: 22, weight: .bold)).foregroundStyle(Color.evPurple)
                            .frame(width: 42, height: 42)
                            .background(Color.evCard)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evBorder, lineWidth: 1.5))
                            .cornerRadius(10)
                    }
                    TextField("1", text: $quantity)
                        .keyboardType(.numberPad)
                        .font(.system(size: 18, weight: .bold)).foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .frame(height: 42)
                        .frame(maxWidth: .infinity)
                        .background(Color.evCard)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evBorder, lineWidth: 1.5))
                        .cornerRadius(10)
                    Button { quantity = "\((Int(quantity) ?? 1) + 1)" } label: {
                        Text("+")
                            .font(.system(size: 22, weight: .bold)).foregroundStyle(Color.evPurple)
                            .frame(width: 42, height: 42)
                            .background(Color.evCard)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.evBorder, lineWidth: 1.5))
                            .cornerRadius(10)
                    }
                }
                .padding(.bottom, 18)

                // Cost
                SectionLabel(text: "Your Cost (optional)").padding(.bottom, 10)
                HStack(spacing: 8) {
                    Text("$").font(.system(size: 18, weight: .bold)).foregroundStyle(Color.evSubtext)
                    EVTextField(placeholder: "0.00", text: $costInput, keyboardType: .decimalPad)
                }
                .padding(.bottom, 18)

                // Notes
                SectionLabel(text: "Notes (optional)").padding(.bottom, 10)
                ZStack(alignment: .topLeading) {
                    if notes.isEmpty {
                        Text("e.g. Bought at local shop, tournament promo...")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.evMuted)
                            .padding(16)
                    }
                    TextEditor(text: $notes)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .scrollContentBackground(.hidden)
                        .padding(10)
                        .frame(height: 90)
                }
                .background(Color.evCard)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.evBorder, lineWidth: 1.5))
                .cornerRadius(12)
                .padding(.bottom, 24)

                EVButton(title: saveTitle, loading: saving, action: onSave)
                    .padding(.bottom, 60)
            }
            .padding(16)
        }
    }
}

// ── Add Card Screen (new card from PokéTCG search/scan result) ────────────────

struct AddCardView: View {
    @EnvironmentObject var store: CollectionStore
    @Environment(\.dismiss) var dismiss

    let pokeTCGCard: PokeTCGCard

    @State private var cardType:    CardType      = .raw
    @State private var condition:   CardCondition = .NM
    @State private var foil:        Bool          = false
    @State private var quantity:    String        = "1"
    @State private var costInput:   String        = ""
    @State private var notes:       String        = ""
    @State private var grader:      Grader        = .PSA
    @State private var gradeInput:  String        = ""
    @State private var certNumber:  String        = ""
    @State private var saving:      Bool          = false
    @State private var error:       String        = ""

    var body: some View {
        ZStack {
            Color.evBg.ignoresSafeArea()
            AddEditCardForm(
                cardName:   pokeTCGCard.name,
                setName:    pokeTCGCard.set.name,
                cardNumber: pokeTCGCard.number,
                rarity:     pokeTCGCard.rarity ?? "",
                imageURL:   pokeTCGCard.images?.large ?? pokeTCGCard.images?.small ?? "",
                marketPrice: pokeTCGCard.marketPrice(foil: foil),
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
                saveTitle:  "Add to Collection"
            ) {
                handleSave()
            }
        }
        .navigationTitle("Add Card")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Cancel") { dismiss() }
                    .foregroundStyle(Color.evSubtext)
            }
        }
        .alert("Error", isPresented: .constant(!error.isEmpty)) {
            Button("OK") { error = "" }
        } message: { Text(error) }
    }

    func handleSave() {
        let qty = max(1, Int(quantity) ?? 1)
        if cardType == .graded {
            guard let g = Double(gradeInput), g >= 1, g <= 10 else {
                error = "Please enter a grade between 1 and 10"
                return
            }
        }
        saving = true
        let costCents = costInput.isEmpty ? 0 : Int((Double(costInput) ?? 0) * 100)
        let grade: Double? = cardType == .graded ? Double(gradeInput) : nil
        let card = CollectionCard(
            id:           UUID().uuidString,
            card_id:      pokeTCGCard.id,
            card_name:    pokeTCGCard.name,
            set_id:       pokeTCGCard.set.id,
            set_name:     pokeTCGCard.set.name,
            card_number:  pokeTCGCard.number,
            rarity:       pokeTCGCard.rarity ?? "",
            image_small:  pokeTCGCard.images?.small ?? "",
            image_large:  pokeTCGCard.images?.large ?? "",
            type:         cardType,
            quantity:     qty,
            condition:    cardType == .raw ? condition : .NM,
            foil:         cardType == .raw ? foil : false,
            cost_cents:   costCents,
            grader:       cardType == .graded ? grader : nil,
            grade:        grade,
            cert_number:  cardType == .graded && !certNumber.isEmpty ? certNumber : nil,
            grade_label:  (cardType == .graded && grade != nil) ? CollectionCard.gradeLabel(grader: grader, grade: grade!) : nil,
            notes:        notes.isEmpty ? nil : notes,
            market_price: pokeTCGCard.marketPrice(foil: foil),
            date_added:   ISO8601DateFormatter().string(from: Date())
        )
        store.addCard(card)
        saving = false
        dismiss()
    }
}

// ── Wrapping HStack for chips ─────────────────────────────────────────────────

// Horizontal scrolling chip row (iOS 16 compatible)
struct WrappingHStack<Content: View>: View {
    let spacing: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) {
                content()
            }
            .padding(.horizontal, 2)
        }
    }
}

// Simple wrapping approach using FlowLayout-style VStack/HStack
struct ChipRow<T: Identifiable & Hashable, Content: View>: View {
    let items: [T]
    let spacing: CGFloat
    let content: (T) -> Content

    var body: some View {
        // Use a simple scrollable HStack for now
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: spacing) {
                ForEach(items, id: \.self) { item in
                    content(item)
                }
            }
        }
    }
}
