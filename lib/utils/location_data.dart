class LocationData {
  static const Map<String, Map<String, Map<String, List<String>>>> hierarchy = {
    'India': {
      'Andhra Pradesh': {
        'Kakinada': ['Thallarevu', 'Korangi', 'Yanam', 'Sarpavaram'],
        'East Godavari': ['Rajahmundry', 'Kovvur', 'Nidadavole'],
        'Visakhapatnam': ['Madhurawada', 'Gajuwaka', 'Seethammadhara'],
      },
      'Telangana': {
        'Hyderabad': ['Madhapur', 'Kukatpally', 'Banjara Hills'],
        'Rangareddy': ['Gachibowli', 'Manikonda'],
      },
      'Karnataka': {
        'Bangalore': ['Indiranagar', 'Koramangala', 'Whitefield'],
      },
    },
    'USA': {
      'California': {
        'Los Angeles': ['Santa Monica', 'Hollywood'],
        'San Francisco': ['SoMa', 'Mission District'],
      },
      'New York': {
        'New York City': ['Manhattan', 'Brooklyn', 'Queens'],
      },
    },
  };

  static List<String> getCountries() => hierarchy.keys.toList();

  static List<String> getStates(String country) =>
      hierarchy[country]?.keys.toList() ?? [];

  static List<String> getDistricts(String country, String state) =>
      hierarchy[country]?[state]?.keys.toList() ?? [];

  static List<String> getVillages(String country, String state, String district) =>
      hierarchy[country]?[state]?[district] ?? [];

  static String formatLocation(String country, String state, String district, String village) {
    return '$country|$state|$district|$village';
  }

  static Map<String, String> parseLocation(String? location) {
    if (location == null || !location.contains('|')) {
      return {
        'country': 'India',
        'state': 'Andhra Pradesh',
        'district': 'Kakinada',
        'village': location ?? 'Thallarevu',
      };
    }
    final parts = location.split('|');
    return {
      'country': parts.length > 0 ? parts[0] : 'India',
      'state': parts.length > 1 ? parts[1] : 'Andhra Pradesh',
      'district': parts.length > 2 ? parts[2] : 'Kakinada',
      'village': parts.length > 3 ? parts[3] : 'Thallarevu',
    };
  }
}
