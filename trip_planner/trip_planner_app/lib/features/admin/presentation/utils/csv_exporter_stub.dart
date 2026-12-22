/// Non-web fallback: file download is not triggered; caller copies to clipboard.
Future<bool> downloadCsvFile(String filename, String csvContent) async {
  return false;
}
