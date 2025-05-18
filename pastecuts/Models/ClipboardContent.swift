//
//  ClipboardContent.swift
//  pastecuts
//
//  Created by huan li on 2025/1/30.
//

import Foundation
import AppKit

enum ClipboardContent: Codable, Equatable {
  case text(String)
  case image(Data)
  case file(URL)
  
  enum CodingKeys: String, CodingKey {
    case type, value
  }
  
  enum ContentType: String, Codable {
    case text, image, file
  }
  
  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    let type = try container.decode(ContentType.self, forKey: .type)
    
    switch type {
    case .text:
      let value = try container.decode(String.self, forKey: .value)
      self = .text(value)
    case .image:
      let value = try container.decode(Data.self, forKey: .value)
      self = .image(value)
    case .file:
      let path = try container.decode(String.self, forKey: .value)
      self = .file(URL(fileURLWithPath: path))
    }
  }
  
  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    
    switch self {
    case .text(let string):
      try container.encode(ContentType.text, forKey: .type)
      try container.encode(string, forKey: .value)
    case .image(let data):
      try container.encode(ContentType.image, forKey: .type)
      try container.encode(data, forKey: .value)
    case .file(let url):
      try container.encode(ContentType.file, forKey: .type)
      try container.encode(url.path, forKey: .value)
    }
  }
}