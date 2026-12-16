import SwiftUI

// Headings use Cinzel's small capitals. The tighter sans keeps mixed numbers and prose readable.
extension Font {
  static let watchTitle = Font.custom("CinzelRoman-Bold", size: 24, relativeTo: .title2)
  static let watchHeading = Font.custom("CinzelRoman-Bold", size: 19, relativeTo: .headline)
  static let watchName = Font.custom("CinzelRoman-Bold", size: 16, relativeTo: .subheadline)
  static let towerName = Font.custom("CinzelRoman-Bold", size: 13, relativeTo: .caption)
  static let prose = Font.custom("AlegreyaSans-Medium", size: 18, relativeTo: .body)
  static let action = Font.custom("AlegreyaSans-Bold", size: 19, relativeTo: .headline)
  static let detail = Font.custom("AlegreyaSans-Medium", size: 16, relativeTo: .footnote)
  static let hud = Font.custom("AlegreyaSans-Bold", size: 16, relativeTo: .subheadline)
  static let counter = Font.custom("AlegreyaSans-Black", size: 19, relativeTo: .headline).monospacedDigit()
  static let tag = Font.custom("AlegreyaSans-Black", size: 14, relativeTo: .caption)
}

extension Color {
  static let ink = Color(red: 0.045, green: 0.064, blue: 0.105)
  static let slate = Color(red: 0.117, green: 0.17, blue: 0.235)
  static let brass = Color(red: 0.73, green: 0.49, blue: 0.23)
  static let gold = Color(red: 1, green: 0.83, blue: 0.49)
  static let paper = Color(red: 1, green: 0.955, blue: 0.86)
  static let mist = Color(red: 0.76, green: 0.83, blue: 0.89)
  static let rare = Color(red: 0.48, green: 0.78, blue: 1)
  static let epic = Color(red: 0.83, green: 0.66, blue: 1)
  static let legend = Color(red: 1, green: 0.68, blue: 0.31)
  static let seaGlass = Color(red: 0.45, green: 0.93, blue: 0.85)
  static let emberRed = Color(red: 1, green: 0.52, blue: 0.45)
}

extension View {
  func inscription(_ font: Font = .watchHeading) -> some View {
    self.font(font).tracking(0.35).foregroundStyle(Color.gold)
      .shadow(color: .black.opacity(0.65), radius: 1, y: 1)
      .accessibilityAddTraits(.isHeader)
  }

  func plaque(_ selected: Bool = false, radius: CGFloat = 11) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    let rim: [Color] = selected ? [.paper, .gold, .brass] : [.gold.opacity(0.78), .brass.opacity(0.56), .brass]
    return background(
      LinearGradient(colors: selected ? [Color(red: 0.09, green: 0.35, blue: 0.34), .ink] : [.slate, .ink],
        startPoint: .top, endPoint: .bottom), in: shape
    )
    .overlay(shape.strokeBorder(LinearGradient(colors: rim, startPoint: .top, endPoint: .bottom),
      lineWidth: selected ? 2 : 1))
  }

  func primaryStyle() -> some View {
    self.font(.action).tracking(0.25).foregroundStyle(Color.ink)
      .lineLimit(1).minimumScaleFactor(0.75)
      .frame(maxWidth: .infinity, minHeight: 46)
      .background(
        LinearGradient(colors: [.paper, .gold, .brass], startPoint: .top, endPoint: .bottom),
        in: .rect(cornerRadius: 11)
      )
      .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gold))
  }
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

extension Drop {
  // Old saves store a system symbol, sometimes shared by several items. Resolve by the unique name.
  var mark: String {
    if let rune = Rune.allCases.first(where: { $0.name == name }) { return "rune-" + rune.rawValue }
    if let relic = Relic.allCases.first(where: { $0.name == name }) { return "relic-" + relic.rawValue }
    return "crest"
  }
}
