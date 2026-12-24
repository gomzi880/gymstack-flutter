/// Offline-resilient Indian States/UTs and Cities catalog for Gym Registration.
/// Mirrors `LocationController::$defaultLocations` and ensures the City dropdown
/// always populates cleanly even if `/api/locations/*` is unavailable.
class IndianLocations {
  IndianLocations._();

  static const String otherCityOption = 'Other (Enter City)';

  static const Map<String, List<String>> citiesByState = {
    'Andhra Pradesh': [
      'Visakhapatnam',
      'Vijayawada',
      'Guntur',
      'Nellore',
      'Kurnool',
      'Tirupati',
      'Rajahmundry',
      'Kakinada',
    ],
    'Arunachal Pradesh': ['Itanagar', 'Naharlagun', 'Pasighat', 'Tawang'],
    'Assam': ['Guwahati', 'Silchar', 'Dibrugarh', 'Jorhat', 'Nagaon', 'Tezpur'],
    'Bihar': [
      'Patna',
      'Gaya',
      'Bhagalpur',
      'Muzaffarpur',
      'Purnia',
      'Darbhanga',
    ],
    'Chandigarh': ['Chandigarh'],
    'Chhattisgarh': ['Raipur', 'Bhilai', 'Bilaspur', 'Korba', 'Durg'],
    'Delhi': [
      'New Delhi',
      'North Delhi',
      'South Delhi',
      'East Delhi',
      'West Delhi',
      'Dwarka',
      'Rohini',
    ],
    'Goa': ['Panaji', 'Margao', 'Vasco da Gama', 'Mapusa', 'Ponda'],
    'Gujarat': [
      'Ahmedabad',
      'Surat',
      'Vadodara',
      'Rajkot',
      'Bhavnagar',
      'Jamnagar',
      'Gandhinagar',
      'Junagadh',
      'Anand',
    ],
    'Haryana': [
      'Gurugram',
      'Faridabad',
      'Panipat',
      'Ambala',
      'Karnal',
      'Hisar',
      'Rohtak',
      'Panchkula',
    ],
    'Himachal Pradesh': ['Shimla', 'Dharamshala', 'Manali', 'Solan', 'Mandi'],
    'Jammu and Kashmir': ['Srinagar', 'Jammu', 'Anantnag', 'Udhampur'],
    'Jharkhand': [
      'Ranchi',
      'Jamshedpur',
      'Dhanbad',
      'Bokaro',
      'Hazaribagh',
      'Deoghar',
    ],
    'Karnataka': [
      'Bengaluru',
      'Mysuru',
      'Hubli',
      'Mangalore',
      'Belgaum',
      'Davangere',
      'Bellary',
    ],
    'Kerala': [
      'Thiruvananthapuram',
      'Kochi',
      'Kozhikode',
      'Thrissur',
      'Kollam',
      'Kannur',
    ],
    'Madhya Pradesh': [
      'Bhopal',
      'Indore',
      'Gwalior',
      'Jabalpur',
      'Ujjain',
      'Sagar',
      'Rewa',
    ],
    'Maharashtra': [
      'Mumbai',
      'Pune',
      'Nagpur',
      'Thane',
      'Nashik',
      'Navi Mumbai',
      'Aurangabad',
      'Solapur',
      'Amravati',
      'Kolhapur',
      'Nanded',
    ],
    'Manipur': ['Imphal', 'Thoubal'],
    'Meghalaya': ['Shillong', 'Tura'],
    'Mizoram': ['Aizawl', 'Lunglei'],
    'Nagaland': ['Kohima', 'Dimapur'],
    'Odisha': [
      'Bhubaneswar',
      'Cuttack',
      'Rourkela',
      'Berhampur',
      'Sambalpur',
      'Puri',
    ],
    'Puducherry': ['Puducherry', 'Karaikal'],
    'Punjab': [
      'Ludhiana',
      'Amritsar',
      'Jalandhar',
      'Patiala',
      'Bathinda',
      'Mohali',
    ],
    'Rajasthan': [
      'Jaipur',
      'Jodhpur',
      'Udaipur',
      'Kota',
      'Bikaner',
      'Ajmer',
      'Bhilwara',
    ],
    'Sikkim': ['Gangtok', 'Namchi'],
    'Tamil Nadu': [
      'Chennai',
      'Coimbatore',
      'Madurai',
      'Tiruchirappalli',
      'Salem',
      'Tiruppur',
      'Erode',
    ],
    'Telangana': [
      'Hyderabad',
      'Warangal',
      'Nizamabad',
      'Karimnagar',
      'Khammam',
    ],
    'Tripura': ['Agartala', 'Udaipur'],
    'Uttar Pradesh': [
      'Lucknow',
      'Kanpur',
      'Agra',
      'Varanasi',
      'Noida',
      'Greater Noida',
      'Ghaziabad',
      'Meerut',
      'Prayagraj',
      'Bareilly',
    ],
    'Uttarakhand': [
      'Dehradun',
      'Haridwar',
      'Roorkee',
      'Haldwani',
      'Rishikesh',
    ],
    'West Bengal': [
      'Kolkata',
      'Howrah',
      'Durgapur',
      'Siliguri',
      'Asansol',
      'Bardhaman',
    ],
  };

  static List<String> get states => citiesByState.keys.toList();

  static List<String> citiesFor(String state) {
    final exact = citiesByState[state];
    if (exact != null) return List<String>.from(exact);
    final lower = state.trim().toLowerCase();
    for (final entry in citiesByState.entries) {
      if (entry.key.toLowerCase() == lower) {
        return List<String>.from(entry.value);
      }
    }
    return <String>[];
  }
}
