import AppKit

// 定义自定义的 NSPasteboard.PasteboardType
extension NSPasteboard.PasteboardType {
  static let customType = NSPasteboard.PasteboardType("com.yourapp.pastecuts.customType")
}

// 新增枚举类型来表示剪贴板内容类型
enum ClipboardContent: Codable {
  case text(String)
  case image(NSImage)
  case file(URL)

  enum CodingKeys: String, CodingKey {
    case type, value
  }

  // 自定义编码方法
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    switch self {
    case let .text(text):
      try container.encode("text", forKey: .type)
      try container.encode(text, forKey: .value)
    case let .image(image):
      if let imageData = image.tiffRepresentation {
        try container.encode("image", forKey: .type)
        try container.encode(imageData.base64EncodedString(), forKey: .value)
      }
    case let .file(url):
      try container.encode("file", forKey: .type)
      try container.encode(url.absoluteString, forKey: .value)
    }
  }

  // 自定义解码方法
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let type = try container.decode(String.self, forKey: .type)
    switch type {
    case "text":
      let text = try container.decode(String.self, forKey: .value)
      self = .text(text)
    case "image":
      let imageDataString = try container.decode(String.self, forKey: .value)
      if let imageData = Data(base64Encoded: imageDataString), let image = NSImage(data: imageData) {
        self = .image(image)
      } else {
        throw DecodingError.dataCorruptedError(forKey: .value, in: container, debugDescription: "Invalid image data")
      }
    case "file":
      let urlString = try container.decode(String.self, forKey: .value)
      if let url = URL(string: urlString) {
        self = .file(url)
      } else {
        throw DecodingError.dataCorruptedError(forKey: .value, in: container, debugDescription: "Invalid URL")
      }
    default:
      throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Invalid type")
    }
  }
}

// 定义剪贴板项目
struct ClipboardItem: Identifiable, Codable {
  var id = UUID()
  let contents: [ClipboardContent]
  let sourceAppName: String?
  let sourceAppIcon: NSImage?

  enum CodingKeys: String, CodingKey {
    case id, contents, sourceAppName, sourceAppIcon
  }

  // 添加显式初始化方法
  init(contents: [ClipboardContent], sourceAppName: String?, sourceAppIcon: NSImage?) {
    self.contents = contents
    self.sourceAppName = sourceAppName
    self.sourceAppIcon = sourceAppIcon
  }

  // 自定义编码方法
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(contents, forKey: .contents)
    try container.encode(sourceAppName, forKey: .sourceAppName)
    // sourceAppIcon 需要特殊处理，因为 NSImage 不直接支持编码
    if let iconData = sourceAppIcon?.tiffRepresentation {
      try container.encode(iconData.base64EncodedString(), forKey: .sourceAppIcon)
    }
  }

  // 自定义解码方法
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(UUID.self, forKey: .id)
    contents = try container.decode([ClipboardContent].self, forKey: .contents)
    sourceAppName = try container.decodeIfPresent(String.self, forKey: .sourceAppName)
    if let iconDataString = try container.decodeIfPresent(String.self, forKey: .sourceAppIcon),
       let iconData = Data(base64Encoded: iconDataString)
    {
      sourceAppIcon = NSImage(data: iconData)
    } else {
      sourceAppIcon = nil
    }
  }
}
