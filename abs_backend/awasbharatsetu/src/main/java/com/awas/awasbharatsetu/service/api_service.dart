class ApiService{
    Future<List<dynamic>> getSetbacks({
  required String state,
  required String buildingType,
  required double plotArea,
  required String roadType,
}) async {
  final url = Uri.parse(
      "http://192.168.1.38:8080/api/setbacks/filter?state=$state&buildingType=$buildingType&plotArea=$plotArea&roadType=$roadType");

  try {
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data; // List of setbacks
    } else {
      debugPrint("Backend returned error: ${response.body}");
    }
  } catch (e) {
    debugPrint("Error fetching setbacks: $e");
  }

  return [];
}
}