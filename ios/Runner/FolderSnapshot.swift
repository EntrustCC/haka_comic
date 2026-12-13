import Foundation

/// 仅复制到本次请求创建的缓存目录。调用方在导入完成后负责清理成功的快照。
struct FolderSnapshot {
  var recursive = true
  var includeFiles = true

  func create(from folderURL: URL, cacheRoot: URL) throws -> [String: Any] {
    let didAccess = folderURL.startAccessingSecurityScopedResource()
    defer {
      if didAccess {
        folderURL.stopAccessingSecurityScopedResource()
      }
    }

    var isDirectory: ObjCBool = false
    guard
      FileManager.default.fileExists(atPath: folderURL.path, isDirectory: &isDirectory),
      isDirectory.boolValue
    else {
      throw NSError(
        domain: "HakaFolderPickerPlugin",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "Selected URL is not a directory."]
      )
    }

    let folderName = folderURL.lastPathComponent.isEmpty ? "folder" : folderURL.lastPathComponent
    let snapshotDir = cacheRoot.appendingPathComponent(
      "\(Int(Date().timeIntervalSince1970 * 1000))_\(UUID().uuidString)_\(sanitizeForPath(folderName))",
      isDirectory: true
    )
    try FileManager.default.createDirectory(
      at: snapshotDir,
      withIntermediateDirectories: true,
      attributes: nil
    )

    var files = [[String: Any]]()
    do {
      try copyFolderContents(
        from: folderURL,
        to: snapshotDir,
        snapshotRoot: snapshotDir,
        files: &files
      )
    } catch {
      // 失败时 Dart 端拿不到快照路径，只移除本次创建的半成品。
      try? FileManager.default.removeItem(at: snapshotDir)
      throw error
    }

    return [
      "name": folderName,
      "localPath": snapshotDir.path,
      "files": files,
    ]
  }

  private func copyFolderContents(
    from sourceURL: URL,
    to destinationURL: URL,
    snapshotRoot: URL,
    files: inout [[String: Any]]
  ) throws {
    let resourceKeys: [URLResourceKey] = includeFiles
      ? [.isDirectoryKey, .fileSizeKey]
      : [.isDirectoryKey]
    let keys = Set(resourceKeys)
    let children = try FileManager.default.contentsOfDirectory(
      at: sourceURL,
      includingPropertiesForKeys: resourceKeys,
      options: [.skipsHiddenFiles]
    )

    for childURL in children {
      let values = try childURL.resourceValues(forKeys: keys)
      let isDirectory = values.isDirectory ?? false
      let destinationChildURL = destinationURL.appendingPathComponent(
        childURL.lastPathComponent,
        isDirectory: isDirectory
      )

      if isDirectory {
        guard recursive else {
          continue
        }
        try FileManager.default.createDirectory(
          at: destinationChildURL,
          withIntermediateDirectories: true,
          attributes: nil
        )
        try copyFolderContents(
          from: childURL,
          to: destinationChildURL,
          snapshotRoot: snapshotRoot,
          files: &files
        )
        continue
      }

      try FileManager.default.copyItem(at: childURL, to: destinationChildURL)
      guard includeFiles else { continue }
      // 部分文件提供商不返回类型信息，不能因此丢弃已成功复制的文件。
      let typeIdentifier = try? childURL.resourceValues(forKeys: [.typeIdentifierKey]).typeIdentifier
      files.append([
        "name": childURL.lastPathComponent,
        "relativePath": relativePath(from: snapshotRoot, to: destinationChildURL),
        "localPath": destinationChildURL.path,
        "size": values.fileSize ?? 0,
        "mimeType": typeIdentifier ?? NSNull(),
      ])
    }
  }

  private func relativePath(from rootURL: URL, to targetURL: URL) -> String {
    let rootPath = rootURL.path
    let targetPath = targetURL.path
    guard targetPath.hasPrefix(rootPath) else {
      return targetURL.lastPathComponent
    }

    let index = targetPath.index(targetPath.startIndex, offsetBy: rootPath.count)
    let suffix = String(targetPath[index...])
      .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    return suffix.replacingOccurrences(of: "\\", with: "/")
  }

  private func sanitizeForPath(_ name: String) -> String {
    return name.replacingOccurrences(
      of: #"[\\/:*?"<>|]"#,
      with: "_",
      options: .regularExpression
    )
  }
}
