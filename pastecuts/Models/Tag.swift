//
//  Tag.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import SwiftUI

struct Tag: Identifiable, Codable, Equatable, Hashable {
  var id: UUID
  var name: String
  var color: Color
  
  init(id: UUID = UUID(), name: String, color: Color = .blue) {
    self.id = id
    self.name = name
    self.color = color
  }
  
  enum CodingKeys: String, CodingKey {
    case id, name, colorData
  }
  
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(UUID.self, forKey: .id)
    name = try container.decode(String.self, forKey: .name)
    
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