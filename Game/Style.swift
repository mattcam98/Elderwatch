import SwiftUI

// Cinzel is reserved for titles and section heads, where its carved capitals read as the Watch's
// voice. Names, numbers and prose use Alegreya Sans, which stays legible at HUD sizes.
extension Font {
  static let watchTitle = Font.custom("CinzelRoman-Bold", size: 22, relativeTo: .title2)
  static let watchHeading = Font.custom("CinzelRoman-Bold", size: 17, relativeTo: .headline)
  static let watchName = Font.custom("AlegreyaSans-Bold", size: 18, relativeTo: .subheadline)
  static let towerName = Font.custom("AlegreyaSans-Bold", size: 14, relativeTo: .caption)
  static let prose = Font.custom("AlegreyaSans-Medium", size: 17, relativeTo: .body)
  static let action = Font.custom("AlegreyaSans-Bold", size: 18, relativeTo: .headline)
  static let detail = Font.custom("AlegreyaSans-Medium", size: 15, relativeTo: .footnote)
  static let hud = Font.custom("AlegreyaSans-Bold", size: 15, relativeTo: .subheadline)
  static let counter = Font.custom("AlegreyaSans-Black", size: 19, relativeTo: .headline).monospacedDigit()
  static let tag = Font.custom("AlegreyaSans-Black", size: 12, relativeTo: .caption)
  /// Titles inside list rows and option cards.
  static let rowTitle = Font.custom("AlegreyaSans-Bold", size: 16, relativeTo: .subheadline)
  /// Small capitals over a group of rows.
  static let label = Font.custom("AlegreyaSans-Black", size: 12.5, relativeTo: .caption)
}

// A warm night palette: umber surfaces, parchment text and one brass accent. Element and rarity
// hues are muted so they sit beside the painted field rather than on top of it.
extension Color {
  /// Page and HUD background.
  static let ink = Color(red: 0.075, green: 0.07, blue: 0.062)
  /// Panel surface.
  static let slate = Color(red: 0.118, green: 0.11, blue: 0.098)
  /// Controls and cards resting on a surface.
  static let raised = Color(red: 0.165, green: 0.153, blue: 0.135)
  /// Hairline borders and dividers.
  static let line = Color(red: 0.27, green: 0.245, blue: 0.21)
  static let brass = Color(red: 0.72, green: 0.57, blue: 0.36)
  static let gold = Color(red: 0.9, green: 0.78, blue: 0.56)
  static let paper = Color(red: 0.94, green: 0.91, blue: 0.85)
  static let mist = Color(red: 0.66, green: 0.63, blue: 0.57)
  static let uncommon = Color(red: 0.56, green: 0.8, blue: 0.5)
  static let rare = Color(red: 0.55, green: 0.73, blue: 0.87)
  static let epic = Color(red: 0.74, green: 0.64, blue: 0.9)
  static let legend = Color(red: 0.92, green: 0.66, blue: 0.38)
  static let seaGlass = Color(red: 0.55, green: 0.79, blue: 0.72)
  static let emberRed = Color(red: 0.88, green: 0.5, blue: 0.41)
}

extension View {
  func inscription(_ font: Font = .watchHeading) -> some View {
    self.font(font).tracking(0.6).foregroundStyle(Color.gold)
      .accessibilityAddTraits(.isHeader)
  }

  /// A control or card: a flat raised surface with a hairline edge. Selection adds a brass edge and
  /// a faint brass wash rather than a change of hue.
  func plaque(_ selected: Bool = false, radius: CGFloat = 10) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    return background(
      shape.fill(Color.raised)
        .overlay(shape.fill(Color.brass.opacity(selected ? 0.14 : 0)))
        .overlay(alignment: .top) {
          // A soft top light gives the surface a little thickness.
          shape.fill(LinearGradient(colors: [.white.opacity(0.045), .clear], startPoint: .top, endPoint: .center))
        }
    )
    .overlay(shape.strokeBorder(selected ? Color.brass : Color.line, lineWidth: selected ? 1.5 : 1))
  }

  /// The large panel that holds a page.
  func panelSurface(radius: CGFloat = 18) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    return background(shape.fill(Color.slate))
      .overlay(shape.strokeBorder(Color.line, lineWidth: 1))
      .shadow(color: .black.opacity(0.5), radius: 24, y: 10)
  }

  func primaryStyle() -> some View {
    let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
    return self.font(.action).tracking(0.2).foregroundStyle(Color.ink)
      .lineLimit(1).minimumScaleFactor(0.75)
      .frame(maxWidth: .infinity, minHeight: 46)
      .background(
        shape.fill(LinearGradient(colors: [Color.gold, Color.brass], startPoint: .top, endPoint: .bottom))
      )
      .overlay(shape.strokeBorder(Color.white.opacity(0.18), lineWidth: 1))
  }
}

/// A one-point rule between sections.
struct Rule: View {
  var body: some View { Rectangle().fill(Color.line).frame(height: 1).accessibilityHidden(true) }
}

// Unavailable rows still explain goals and effects. Leave those readable and dim only the action.
struct PanelButton: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.opacity(configuration.isPressed ? 0.74 : 1)
  }
}

struct Mark: View {
  let name: String
  let size: CGFloat
  init(_ name: String, _ size: CGFloat = 22) {
    self.name = name
    self.size = size
  }
  var body: some View {
    Art("mark-" + name).frame(width: size, height: size)
  }
}

/// An elite foe's ring, in the colour it wears on the field.
struct EliteRing: View {
  let trait: Trait
  var size: CGFloat = 22
  var body: some View {
    let colour = Color(trait.tint)
    Circle().fill(colour.opacity(0.2))
      .overlay(Circle().strokeBorder(colour, lineWidth: max(2, size / 9)))
      .frame(width: size, height: size)
      .accessibilityHidden(true)
  }
}

extension Drop {
  // Old saves store a system symbol, sometimes shared by several items. Resolve by the unique name.
  var mark: String {
    if let rune = Rune.allCases.first(where: { $0.name == name }) { return "rune-" + rune.rawValue }
    if let charm = Perk.allCases.first(where: { $0.arm == nil && $0.name == name }) { return "relic-" + charm.rawValue }
    return "crest"
  }
}

/// A gear piece's picture: charms keep the relic marks, other pieces use their rendered art.
struct ItemIcon: View {
  let item: Item?
  let slot: Slot
  var size: CGFloat = 34
  var body: some View {
    if slot == .charm {
      if let perk = item?.perk { Mark("relic-" + perk.rawValue, size) } else { Mark("socket", size * 0.8) }
    } else {
      Art(item?.art ?? "gear-" + slot.rawValue).frame(width: size, height: size)
    }
  }
}

// MARK: Panel kit
// Every page is built from these few pieces so rows, states and spacing stay consistent.

/// A small-capitals heading over a group, with an optional count on the right and a short note.
struct GroupLabel: View {
  let title: String
  var value: String? = nil
  var note: String? = nil
  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      HStack(alignment: .firstTextBaseline) {
        Text(title.uppercased()).font(.label).tracking(1.2).foregroundStyle(Color.brass)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 8)
        if let value { Text(value).font(.detail.monospacedDigit()).foregroundStyle(Color.mist) }
      }
      if let note {
        Text(note).font(.detail).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
      }
    }
    .padding(.top, 10).padding(.bottom, 1)
  }
}

/// One list item: a fixed-width leading mark, a title with an optional line of detail and a
/// trailing state. Selection uses the shared plaque edge.
struct Row<Leading: View, Trailing: View>: View {
  let title: String
  var subtitle: String? = nil
  var tint: Color = .paper
  var selected = false
  /// Placeholder rows, such as undiscovered items, take less height.
  var compact = false
  @ViewBuilder var leading: () -> Leading
  @ViewBuilder var trailing: () -> Trailing
  @Environment(\.dynamicTypeSize) private var type
  var body: some View {
    // At accessibility sizes the state moves under the text, so the text keeps the full width.
    let stacked = type.isAccessibilitySize
    HStack(spacing: 12) {
      leading().frame(width: 40)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.rowTitle).foregroundStyle(tint)
        if let subtitle {
          Text(subtitle).font(.detail).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
        }
        if stacked { trailing().padding(.top, 4) }
      }
      Spacer(minLength: 4)
      if !stacked { trailing() }
    }
    .padding(.horizontal, 12).padding(.vertical, compact ? 6 : 9)
    .frame(maxWidth: .infinity, minHeight: compact ? 44 : 56, alignment: .leading)
    .contentShape(Rectangle())
    .plaque(selected)
  }
}

/// A compact state or price. Filled pills mark the one action worth taking now.
struct Pill: View {
  let text: String
  var tone: Color = .mist
  var filled = false
  init(_ text: String, _ tone: Color = .mist, filled: Bool = false) {
    self.text = text
    self.tone = tone
    self.filled = filled
  }
  var body: some View {
    Text(text).font(.tag).tracking(0.3).lineLimit(1).fixedSize()
      .foregroundStyle(filled ? Color.ink : tone)
      .padding(.horizontal, 9).frame(minHeight: 24)
      .background(Capsule().fill(filled ? tone : tone.opacity(0.12)))
      .overlay(Capsule().strokeBorder(tone.opacity(filled ? 0 : 0.4), lineWidth: 1))
  }
}

/// Sub-pages within a tab. A dot marks a segment with something to act on.
struct Segments: View {
  let items: [String]
  @Binding var selection: Int
  var badges: Set<Int> = []
  var body: some View {
    let inner = RoundedRectangle(cornerRadius: 7, style: .continuous)
    let outer = RoundedRectangle(cornerRadius: 10, style: .continuous)
    HStack(spacing: 4) {
      ForEach(items.indices, id: \.self) { i in
        let on = i == selection
        Button {
          selection = i
        } label: {
          Text(items[i]).font(.hud).lineLimit(1).minimumScaleFactor(0.8)
            .foregroundStyle(on ? Color.paper : Color.mist)
            .frame(maxWidth: .infinity, minHeight: 38)
            .contentShape(Rectangle())
            .background {
              if on { inner.fill(Color.raised).overlay(inner.strokeBorder(Color.brass.opacity(0.85))) }
            }
            .overlay(alignment: .topTrailing) {
              if badges.contains(i) { Circle().fill(Color.gold).frame(width: 6).padding(6) }
            }
            .contentShape(Rectangle())
        }
        .accessibilityAddTraits(on ? .isSelected : [])
        .accessibilityValue(badges.contains(i) ? "Ready to claim" : "")
      }
    }
    .padding(3)
    .background(outer.fill(Color.ink))
    .overlay(outer.strokeBorder(Color.line))
  }
}
