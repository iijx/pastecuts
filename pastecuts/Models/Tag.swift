//
//  Tag.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftUI

enum TagType: String, Codable {
    case appDefault
    case custom
}

struct Tag: Identifiable, Codable, Equatable, Hashable {
  var id: UUID
  var name: String
  var color: Color
  var type: TagType
  
  init(id: UUID = UUID(), name: String, color: Color = .blue, type: TagType = .appDefault) {
    self.id = id
    self.name = name
    self.color = color
    self.type = type
  }
  
  enum CodingKeys: String, CodingKey {
    case id, name, colorData, type
  }
  
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(UUID.self, forKey: .id)
    name = try container.decode(String.self, forKey: .name)
    type = try container.decode(TagType.self, forKey: .type)
    
    if let colorData = try? container.decode(Data.self, forKey: .colorData),
       let color = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: colorData) {
      self.color = Color(color)
    } else {
      self.color = .blue
    }
  }
  
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(name, forKey: .name)
    try container.encode(type, forKey: .type)
    let nsColor = NSColor(self.color)
    if let colorData = try? NSKeyedArchiver.archivedData(withRootObject: nsColor, requiringSecureCoding: false) {
      try container.encode(colorData, forKey: .colorData)
    }
  }
  
  static func == (lhs: Tag, rhs: Tag) -> Bool {
    return lhs.id == rhs.id
  }
  
  func hash(into hasher: inout Hasher) {
    hasher.combine(id)
  }
}