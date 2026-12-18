import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/networking/supabase_client.dart';
import '../../../../core/storage/offline_storage_service.dart';
import '../../../../core/services/app_secrets_service.dart';
import '../../domain/models/attraction_model.dart';
import '../../domain/models/darshan_timing.dart';
import '../../domain/models/destination_model.dart';
import '../../domain/repositories/discovery_repository.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final offlineStorage = ref.watch(offlineStorageServiceProvider);
  return DiscoveryRepositoryImpl(client, offlineStorage);
});

class DiscoveryRepositoryImpl implements DiscoveryRepository {
  final SupabaseClient? _client;
  final OfflineStorageService? _offlineStorage;

  DiscoveryRepositoryImpl([this._client, this._offlineStorage]);

  @override
  Future<List<DestinationModel>> getDestinations() async {
    List<DestinationModel> cached = [];
    if (_offlineStorage != null) {
      cached = await _offlineStorage.getCachedDestinations();
    }

    if (_client != null) {
      try {
        final response = await _client
            .from('destinations')
            .select(
              'id, name_en, name_hi, name_gu, state, description_en, description_hi, description_gu, hero_image_url, is_active',
            )
            .eq('is_active', true)
            .order('name_en');

        final results = (response as List)
            .map(
              (row) => DestinationModel.fromJson(row as Map<String, dynamic>),
            )
            .toList();

        if (_offlineStorage != null && results.isNotEmpty) {
          await _offlineStorage.saveDestinations(results);
        }

        return results;
      } catch (_) {
        if (cached.isNotEmpty) return cached;
      }
    }

    return cached.isNotEmpty ? cached : _masterDestinations;
  }

  List<AttractionModel> _filterAttractions(
    List<AttractionModel> list,
    String? destinationId,
    String? category,
  ) {
    return list.where((attraction) {
      if (destinationId != null && attraction.destinationId != destinationId) {
        return false;
      }
      if (category != null &&
          category.isNotEmpty &&
          attraction.category != category) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<AttractionModel>> getAttractions({
    String? destinationId,
    String? category,
  }) async {
    List<AttractionModel> cached = [];
    if (_offlineStorage != null) {
      cached = await _offlineStorage.getCachedAttractions();
    }

    if (_client != null) {
      try {
        final response = await _client.rpc<dynamic>(
          'get_circuit_attractions',
          params: {'p_destination_id': destinationId, 'p_category': category},
        );

        final results = (response as List)
            .map((row) => AttractionModel.fromJson(row as Map<String, dynamic>))
            .toList();

        if (_offlineStorage != null && results.isNotEmpty) {
          await _offlineStorage.saveAttractions(results);
        }

        return results;
      } catch (_) {
        if (cached.isNotEmpty) {
          return _filterAttractions(cached, destinationId, category);
        }
      }
    }

    if (cached.isNotEmpty) {
      return _filterAttractions(cached, destinationId, category);
    }

    return _filterAttractions(_masterAttractions, destinationId, category);
  }

  @override
  Future<List<AttractionModel>> getNearbyAttractions({
    required double userLat,
    required double userLng,
    double radiusKm = 100.0,
    String? category,
    String? destinationId,
  }) async {
    if (_client != null) {
      try {
        final response = await _client.rpc<dynamic>(
          'get_nearby_attractions',
          params: {
            'p_user_lat': userLat,
            'p_user_lng': userLng,
            'p_radius_km': radiusKm,
            'p_category': category,
            'p_destination_id': destinationId,
          },
        );

        return (response as List)
            .map((row) => AttractionModel.fromJson(row as Map<String, dynamic>))
            .toList();
      } catch (_) {
        // Fallback with Haversine distance calculation
      }
    }

    final filtered = _masterAttractions
        .where((a) {
          if (destinationId != null && a.destinationId != destinationId) {
            return false;
          }
          if (category != null &&
              category.isNotEmpty &&
              a.category != category) {
            return false;
          }
          return true;
        })
        .map((a) {
          final dist = _haversineKm(userLat, userLng, a.latitude, a.longitude);
          return a.copyWith(distanceKm: double.parse(dist.toStringAsFixed(2)));
        })
        .where((a) => a.distanceKm! <= radiusKm)
        .toList();

    filtered.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
    return filtered;
  }

  @override
  Future<AttractionModel?> getAttractionById(String id) async {
    if (_client != null) {
      try {
        final response = await _client.rpc<dynamic>(
          'get_circuit_attractions',
          params: {'p_destination_id': null, 'p_category': null},
        );

        final list = (response as List).map(
          (row) => AttractionModel.fromJson(row as Map<String, dynamic>),
        );
        final match = list.where((item) => item.id == id);
        if (match.isNotEmpty) return match.first;
      } catch (_) {
        // Fallback to local
      }
    }

    try {
      return _masterAttractions.firstWhere((a) => a.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<AttractionModel>> searchPanIndiaLive(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];

    // Layer 1: Check if already present in local catalog
    final q = cleanQuery.toLowerCase();
    final localMatches = _masterAttractions.where((a) {
      return a.nameEn.toLowerCase().contains(q) ||
          a.nameHi.toLowerCase().contains(q) ||
          a.nameGu.toLowerCase().contains(q) ||
          (a.descriptionEn?.toLowerCase().contains(q) ?? false);
    }).toList();

    if (localMatches.isNotEmpty) {
      return localMatches;
    }

    // Layer 2: Call Google / Gemini live intelligence with search grounding
    final geminiApiKey = await AppSecretsService.getSecret('gemini_api_key');
    if (geminiApiKey == null || geminiApiKey.isEmpty) {
      return [];
    }
    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=$geminiApiKey',
    );

    try {
      final prompt = '''
Find tourist, heritage, or pilgrimage attraction information in India for query: "$cleanQuery".
Output ONLY a strict JSON array of objects with these keys (no markdown code blocks, just raw JSON array):
[
  {
    "id": "live_${DateTime.now().millisecondsSinceEpoch}",
    "name_en": "Attraction Name",
    "name_hi": "आकर्षण का नाम",
    "name_gu": "સ્થળનું નામ",
    "category": "temple" | "heritage" | "nature" | "viewpoint",
    "latitude": 20.0,
    "longitude": 75.0,
    "opening_time": "06:00:00",
    "closing_time": "20:00:00",
    "step_count": 20,
    "wheelchair_accessible": true,
    "dress_code_en": "Traditional or decent attire",
    "description_en": "2-3 sentences about this place.",
    "description_hi": "इस स्थान के बारे में 2-3 वाक्य।",
    "description_gu": "આ સ્થળ વિશે ૨-૩ વાક્યો.",
    "best_season": "Oct - Mar (Ideal)",
    "crowd_status": "moderate",
    "hero_image_url": "https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80"
  }
]
''';

      final res = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [{'text': prompt}],
            }
          ]
        }),
      );

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        var text = body['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '';
        text = text.trim();
        if (text.startsWith('```json')) text = text.substring(7);
        if (text.startsWith('```')) text = text.substring(3);
        if (text.endsWith('```')) text = text.substring(0, text.length - 3);
        text = text.trim();

        final parsedList = jsonDecode(text) as List<dynamic>;
        final results = parsedList.map((item) {
          final map = item as Map<String, dynamic>;
          map['destination_id'] = 'pan_india_live';
          map['is_live_google_result'] = true;
          return AttractionModel.fromJson(map);
        }).toList();

        // Layer 3: Cache live results for offline persistence
        if (_offlineStorage != null && results.isNotEmpty) {
          final cached = await _offlineStorage.getCachedAttractions();
          final updated = [...results, ...cached];
          await _offlineStorage.saveAttractions(updated);
        }

        return results;
      }
    } catch (e) {
      debugPrint('searchPanIndiaLive exception: $e');
    }

    return [];
  }

  double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295; // Math.PI / 180
    final a =
        0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a)); // 2 * R * asin...
  }

  // --- Pan-India Circuits & Pilot Master Data ---
  static const List<DestinationModel> _masterDestinations = [
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Mount Abu',
      nameHi: 'माउंट आबू',
      nameGu: 'માઉન્ટ આબુ',
      state: 'Rajasthan',
      descriptionEn: 'The premier hill station of Rajasthan, revered for the world-renowned Dilwara marble temples, Nakki Lake, and the majestic Guru Shikhar summit.',
      descriptionHi: 'राजस्थान का एकमात्र सुरम्य हिल स्टेशन, जो विश्व प्रसिद्ध दिलवाड़ा जैन मंदिरों, नक्की झील और गुरु शिखर के लिए जाना जाता है।',
      descriptionGu: 'રાજસ્થાનનું એકમાત્ર હિલ સ્ટેશન, જે તેના ભવ્ય દેલવાડા જૈન મંદિરો, નખી તળાવ અને ગુરુ શિખર માટે પ્રખ્યાત છે.',
      heroImageUrl: 'https://images.unsplash.com/photo-1596401057633-54a8fe8ef647?auto=format&fit=crop&w=1200&q=80',
      latitude: 24.5926,
      longitude: 72.7156,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000002',
      nameEn: 'Ambaji',
      nameHi: 'अम्बाजी',
      nameGu: 'અંબાજી',
      state: 'Gujarat',
      descriptionEn: 'Major holy pilgrimage centre of Gujarat, home to the revered Arasuri Ambaji Shaktipeeth and the sacred Gabbar Hill where the holy lamp burns eternally.',
      descriptionHi: 'गुजरात का प्रसिद्ध तीर्थ स्थल, जहां आरासुरी मां अंबाजी का प्रमुख शक्तिपीठ और पवित्र गब्बर पर्वत स्थित है।',
      descriptionGu: 'ગુજરાતનું અત્યંત પવિત્ર યાત્રાધામ, જ્યાં આરાસુરી અંબાજી માતાજીનું મહા શક્તિપીઠ અને પવિત્ર ગબ્બર પર્વત આવેલું છે.',
      heroImageUrl: 'https://images.unsplash.com/photo-1609766857041-ed402ea8069a?auto=format&fit=crop&w=1200&q=80',
      latitude: 24.3314,
      longitude: 72.8524,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000003',
      nameEn: 'Varanasi',
      nameHi: 'वाराणसी (काशी)',
      nameGu: 'વારાણસી (કાશી)',
      state: 'Uttar Pradesh',
      descriptionEn: 'The spiritual capital of India along the sacred Ganga, home to Kashi Vishwanath Jyotirlinga and evening Ganga Aarti at Dashashwamedh Ghat.',
      descriptionHi: 'पवित्र गंगा के तट पर भारत की आध्यात्मिक राजधानी, काशी विश्वनाथ ज्योतिर्लिंग और भव्य गंगा आरती।',
      descriptionGu: 'પવિત્ર ગંગા કિનારે ભારતની આધ્યાત્મિક રાજધાની, કાશી વિશ્વનાથ જ્યોતિર્લિંગ અને દશાશ્વમેધ ઘાટની ગંગા આરતી.',
      heroImageUrl: 'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=1200&q=80',
      latitude: 25.3176,
      longitude: 82.9739,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000004',
      nameEn: 'Ayodhya',
      nameHi: 'अयोध्या धाम',
      nameGu: 'અયોધ્યા ધામ',
      state: 'Uttar Pradesh',
      descriptionEn: 'The revered birthplace of Bhagwan Shri Ram on the banks of Saryu River, featuring the magnificent Shri Ram Janmabhoomi Mandir.',
      descriptionHi: 'सरयू नदी के तट पर भगवान श्री राम की पावन जन्मभूमि और भव्य श्री राम जन्मभूमि मंदिर।',
      descriptionGu: 'સરયૂ નદી કિનારે ભગવાન શ્રી રામની પવિત્ર જન્મભૂમિ અને ભવ્ય શ્રી રામ જન્મભૂમિ મંદિર.',
      heroImageUrl: 'https://images.unsplash.com/photo-1620766165457-a8025baa82e0?auto=format&fit=crop&w=1200&q=80',
      latitude: 26.7922,
      longitude: 82.1998,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000005',
      nameEn: 'Rishikesh & Haridwar',
      nameHi: 'ऋषिकेश और हरिद्वार',
      nameGu: 'ઋષિકેશ અને હરિદ્વાર',
      state: 'Uttarakhand',
      descriptionEn: 'The Yoga Capital of the World and sacred gateway to the Himalayas, featuring Har Ki Pauri and Parmarth Niketan Ganga Aarti.',
      descriptionHi: 'योग की वैश्विक राजधानी और हिमालय का पावन प्रवेश द्वार, हर की पौड़ी और परमार्थ निकेतन।',
      descriptionGu: 'વિશ્વની યોગ રાજધાની અને હિમાલયનું પવિત્ર દ્વાર, હર કી પૌડી અને પરમાર્થ નિકેતન.',
      heroImageUrl: 'https://images.unsplash.com/photo-1590856029826-c7a73142bbf1?auto=format&fit=crop&w=1200&q=80',
      latitude: 30.0869,
      longitude: 78.2676,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000006',
      nameEn: 'Tirupati',
      nameHi: 'तिरुपति बालाजी',
      nameGu: 'તિરુપતિ બાલાજી',
      state: 'Andhra Pradesh',
      descriptionEn: 'The divine hill abode of Sri Venkateswara Swamy atop Tirumala hills, one of the world’s most visited pilgrimage shrines.',
      descriptionHi: 'तिरुमला की सप्त पहाड़ियों पर स्थित श्री वेंकटेश्वर स्वामी (बालाजी) का अत्यंत पावन और भव्य धाम।',
      descriptionGu: 'તિરુમલા પર્વત પર બિરાજમાન ભગવાન શ્રી વેંકટેશ્વર સ્વામી (બાલાજી)નું પરમ પવિત્ર તીર્થધામ.',
      heroImageUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80',
      latitude: 13.6833,
      longitude: 79.3500,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000007',
      nameEn: 'Dwarka & Somnath',
      nameHi: 'द्वारका और सोमनाथ',
      nameGu: 'દ્વારકા અને સોમનાથ',
      state: 'Gujarat',
      descriptionEn: 'First of the twelve sacred Jyotirlingas on the Arabian seashore and the golden kingdom of Bhagwan Dwarkadhish.',
      descriptionHi: 'अरब सागर के तट पर प्रथम पावन ज्योतिर्लिंग सोमनाथ और भगवान द्वारकाधीश का पवित्र धाम।',
      descriptionGu: 'પ્રથમ જ્યોતિર્લિંગ શ્રી સોમનાથ મહાદેવ અને ભગવાન દ્વારકાધીશનું સુવર્ણ ધામ.',
      heroImageUrl: 'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?auto=format&fit=crop&w=1200&q=80',
      latitude: 20.8880,
      longitude: 70.4012,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000008',
      nameEn: 'Puri',
      nameHi: 'पुरी (जगन्नाथ धाम)',
      nameGu: 'પુરી (જગન્નાથ ધામ)',
      state: 'Odisha',
      descriptionEn: 'Char Dham coastal sanctuary of Lord Jagannath, Balabhadra and Subhadra, celebrated for the world-famous annual Ratha Yatra.',
      descriptionHi: 'चार धामों में से एक, महाप्रभु जगन्नाथ का पावन तटीय धाम और विश्व प्रसिद्ध रथ यात्रा।',
      descriptionGu: 'ચાર ધામમાંનું એક, ભગવાન જગન્નાથનું પવિત્ર ધામ અને જગપ્રસિદ્ધ રથયાત્રા.',
      heroImageUrl: 'https://images.unsplash.com/photo-1599839575945-a9e5af0c3fa5?auto=format&fit=crop&w=1200&q=80',
      latitude: 19.8135,
      longitude: 85.8312,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000009',
      nameEn: 'Amritsar',
      nameHi: 'अमृतसर (स्वर्ण मंदिर)',
      nameGu: 'અમૃતસર (ગોલ્ડન ટેમ્પલ)',
      state: 'Punjab',
      descriptionEn: 'The spiritual heart of Sikhism, enshrining Sri Harmandir Sahib (The Golden Temple) with the world’s largest community kitchen (Langar).',
      descriptionHi: 'सिख धर्म का पावन केंद्र, सचखंड श्री हरमंदिर साहिब (स्वर्ण मंदिर) और २४ घंटे चलने वाला विशाल लंगर।',
      descriptionGu: 'શીખ ધર્મનું પવિત્ર કેન્દ્ર, શ્રી હરમંદિર સાહિબ (ગોલ્ડન ટેમ્પલ) અને વિશ્વનું સૌથી મોટું લંગર.',
      heroImageUrl: 'https://images.unsplash.com/photo-1514222134-b57cbb8ce073?auto=format&fit=crop&w=1200&q=80',
      latitude: 31.6200,
      longitude: 74.8765,
      isActive: true,
    ),
    DestinationModel(
      id: 'a0000000-0000-0000-0000-000000000010',
      nameEn: 'Hampi',
      nameHi: 'हम्पी (विजयनगर)',
      nameGu: 'હમ્પી (વિજયનગર)',
      state: 'Karnataka',
      descriptionEn: 'UNESCO World Heritage monument showcasing the breathtaking boulder-strewn landscape and magnificent temples of the Vijayanagara Empire.',
      descriptionHi: 'यूनेस्को विश्व धरोहर स्थल, विजयनगर साम्राज्य के विस्मयकारी पत्थर के मंदिर और ऐतिहासिक धरोहर।',
      descriptionGu: 'યુનેસ્કો વર્લ્ડ હેરિટેજ સ્થળ, વિજયનગર સામ્રાજ્યના અદ્ભુત મંદિરો અને ઐતિહાસિક વારસો.',
      heroImageUrl: 'https://images.unsplash.com/photo-1600100397608-f010e42e4e75?auto=format&fit=crop&w=1200&q=80',
      latitude: 15.3350,
      longitude: 76.4600,
      isActive: true,
    ),
  ];

  static const List<AttractionModel> _masterAttractions = [
    // 1. Dilwara Jain Temples (Mount Abu)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000001',
      destinationId: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Dilwara Jain Temples',
      nameHi: 'दिलवाड़ा जैन मंदिर',
      nameGu: 'દેલવાડા જૈન મંદિર',
      category: 'temple',
      latitude: 24.6042,
      longitude: 72.7231,
      openingTime: '06:00:00',
      closingTime: '18:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Devotee Darshan & Pooja',
          nameHi: 'भक्त दर्शन एवं पूजा',
          nameGu: 'ભક્ત દર્શન અને પૂજા',
          time: '06:00 - 12:00',
          descriptionEn:
              'Dedicated darshan for Jain pilgrims performing rituals.',
        ),
        DarshanTiming(
          nameEn: 'General Tourist Entry',
          nameHi: 'सामान्य पर्यटक दर्शन',
          nameGu: 'સામાન્ય પ્રવાસી પ્રવેશ',
          time: '12:00 - 18:00',
          descriptionEn: 'Open to all visitors with silent reverence.',
        ),
      ],
      stepCount: 25,
      wheelchairAccessible: true,
      ropewayAvailable: false,
      doliAvailable: true,
      dressCodeEn: 'Modest attire required. Shoulders and knees must be fully covered. Leather items (belts, wallets) strictly prohibited.',
      dressCodeHi: 'मर्यादित पोशाक अनिवार्य। कंधे और घुटने ढके होने चाहिए। चमड़े की वस्तुएं (बेल्ट, पर्स) पूर्णतः वर्जित हैं।',
      dressCodeGu: 'મર્યાદિત પોશાક ફરજિયાત. ખભા અને ઘૂંટણ ઢંકાયેલા હોવા જોઈએ. ચામડાની ચીજો પ્રતિબંધિત છે.',
      photographyRulesEn: 'Photography and videography are strictly prohibited inside the temple premises.',
      officialPortalUrl: 'https://www.tourism.rajasthan.gov.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1600100397608-f010e421d011?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'World-famous marble temple complex dating from 11th to 13th centuries, renowned for its extraordinarily intricate stone carving artistry.',
      descriptionHi: '11वीं से 13वीं शताब्दी का विश्व प्रसिद्ध संगमरमर मंदिर परिसर, जो अपनी असाधारण नक्काशी और आध्यात्मिक शांति के लिए विख्यात है।',
      descriptionGu: '૧૧મીથી ૧૩મી સદીનું વિશ્વ પ્રસિદ્ધ આરસપહાણનું મંદિર સંકુલ, જે તેની અજોડ કોતરણી માટે સમગ્ર વિશ્વમાં જાણીતું છે.',
      entryFeeInr: 0.0,
    ),

    // 2. Nakki Lake (Mount Abu)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000002',
      destinationId: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Nakki Lake',
      nameHi: 'नक्की झील',
      nameGu: 'નખી તળાવ',
      category: 'nature',
      latitude: 24.5936,
      longitude: 72.7058,
      openingTime: '08:00:00',
      closingTime: '20:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Boating & Promenade Hours',
          nameHi: 'नौकायन एवं भ्रमण समय',
          nameGu: 'બોટિંગ અને ફરવાનો સમય',
          time: '08:00 - 18:30',
          descriptionEn: 'Scenic paddle and motor boating across the lake.',
        ),
      ],
      stepCount: 0,
      wheelchairAccessible: true,
      ropewayAvailable: false,
      doliAvailable: false,
      dressCodeEn: 'Casual comfortable clothing suitable for walking.',
      dressCodeHi: 'घूमने के लिए आरामदायक सामान्य कपड़े।',
      dressCodeGu: 'ફરવા માટે આરામદાયક સામાન્ય કપડાં.',
      photographyRulesEn: 'Open photography permitted.',
      officialPortalUrl: 'https://www.tourism.rajasthan.gov.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Legendary sacred lake believed to have been dug out by gods using their nails (nakh). Ideal for serene evening strolls.',
      descriptionHi: 'पौराणिक मान्यता अनुसार देवताओं द्वारा अपने नाखूनों से खोदी गई पवित्र झील। शाम की सैर के लिए अत्यंत लोकप्रिय।',
      descriptionGu: 'પૌરાણિક માન્યતા મુજબ દેવોએ નખ વડે ખોદેલું પવિત્ર તળાવ. શાંત સાંજ વિતાવવા માટે ઉત્તમ સ્થળ.',
      entryFeeInr: 0.0,
    ),

    // 3. Guru Shikhar & Dattatreya Temple (Mount Abu)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000003',
      destinationId: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Guru Shikhar & Dattatreya Temple',
      nameHi: 'गुरु शिखर एवं दत्तात्रेय मंदिर',
      nameGu: 'ગુરુ શિખર અને દત્તાત્રેય મંદિર',
      category: 'viewpoint',
      latitude: 24.6508,
      longitude: 72.7797,
      openingTime: '06:00:00',
      closingTime: '18:30:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Morning Mangla Darshan',
          nameHi: 'मंगला दर्शन',
          nameGu: 'મંગળા દર્શન',
          time: '06:30 - 11:30',
          descriptionEn: 'Peaceful morning prayers atop the Aravali peak.',
        ),
        DarshanTiming(
          nameEn: 'Evening Aarti',
          nameHi: 'संध्या आरती',
          nameGu: 'સાંજની આરતી',
          time: '17:30 - 18:30',
          descriptionEn: 'Sunset aarti with panoramic mountain vista.',
        ),
      ],
      stepCount: 300,
      wheelchairAccessible: false,
      ropewayAvailable: false,
      doliAvailable: true,
      dressCodeEn: 'Decent attire covering shoulders and knees.',
      dressCodeHi: 'मर्यादित कपड़े अनिवार्य।',
      dressCodeGu: 'મર્યાદિત વસ્ત્રો.',
      photographyRulesEn: 'Allowed outside; restricted inside sanctum.',
      officialPortalUrl: 'https://www.tourism.rajasthan.gov.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Highest peak of the Aravalli range (1,722 m) housing the ancient shrine dedicated to Lord Dattatreya.',
      descriptionHi: 'अरावली पर्वतमाला की सर्वोच्च चोटी (1,722 मी.), जहां भगवान दत्तात्रेय का प्राचीन मंदिर स्थित है।',
      descriptionGu: 'અરવલ્લી પર્વતમાળાનું સૌથી ઊંચું શિખર (૧,૭૨૨ મી.), જ્યાં ભગવાન દત્તાત્રેયનું પ્રાચીન મંદિર આવેલું છે.',
      entryFeeInr: 0.0,
    ),

    // 4. Achalgarh Fort & Temple (Mount Abu)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000004',
      destinationId: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Achalgarh Fort & Temple',
      nameHi: 'अचलगढ़ दुर्ग एवं मंदिर',
      nameGu: 'અચલગઢ કિલ્લો અને મંદિર',
      category: 'heritage',
      latitude: 24.6225,
      longitude: 72.7567,
      openingTime: '06:00:00',
      closingTime: '18:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Achaleshwar Mahadev Pooja',
          nameHi: 'अचलेश्वर महादेव पूजा',
          nameGu: 'અચલેશ્વર મહાદેવ પૂજા',
          time: '06:00 - 12:00',
          descriptionEn: 'Worship of the sacred toe of Lord Shiva.',
        ),
      ],
      stepCount: 180,
      wheelchairAccessible: false,
      ropewayAvailable: false,
      doliAvailable: true,
      dressCodeEn: 'Traditional or respectful casual attire.',
      dressCodeHi: 'पारंपरिक या शालीन पोशाक।',
      dressCodeGu: 'પરંપરાગત કે શાલીન વસ્ત્રો.',
      photographyRulesEn: 'Photography allowed in outer fortress.',
      officialPortalUrl: 'https://www.tourism.rajasthan.gov.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Historic 15th-century fortress built by Rana Kumbha, containing the Achaleshwar Mahadev temple featuring Lord Shiva toe impression.',
      descriptionHi: 'महाराणा कुंभा द्वारा निर्मित 15वीं सदी का ऐतिहासिक दुर्ग, जिसमें अचलेश्वर महादेव मंदिर और नंदी प्रतिमा स्थापित है।',
      descriptionGu: 'રાણા કુંભા દ્વારા નિર્મિત ૧૫મી સદીનો ઐતિહાસિક કિલ્લો, જેમાં અચલેશ્વર મહાદેવનું પવિત્ર મંદિર આવેલું છે.',
      entryFeeInr: 0.0,
    ),

    // 5. Sunset Point (Mount Abu)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000005',
      destinationId: 'a0000000-0000-0000-0000-000000000001',
      nameEn: 'Sunset Point',
      nameHi: 'सनसेट पॉइंट',
      nameGu: 'સનસેટ પોઇન્ટ',
      category: 'viewpoint',
      latitude: 24.5847,
      longitude: 72.6974,
      openingTime: '06:00:00',
      closingTime: '19:30:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Golden Hour Sunset View',
          nameHi: 'सूर्यास्त दर्शन',
          nameGu: 'સૂર્યાસ્ત દર્શન',
          time: '17:00 - 19:00',
          descriptionEn: 'Spectacular sunset view over the valley.',
        ),
      ],
      stepCount: 60,
      wheelchairAccessible: false,
      ropewayAvailable: false,
      doliAvailable: true,
      dressCodeEn: 'Comfortable outdoor attire.',
      dressCodeHi: 'आरामदायक कपड़े।',
      dressCodeGu: 'આરામદાયક કપડાં.',
      photographyRulesEn: 'Photography fully permitted.',
      officialPortalUrl: 'https://www.tourism.rajasthan.gov.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1518457607834-6e8d80c183c5?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Popular vantage point south-west of Nakki Lake offering mesmerizing sunset views against the Aravalli horizon.',
      descriptionHi: 'नक्की झील के पास स्थित सुरम्य स्थल, जहां से अरावली पहाड़ियों के पीछे ढलते सूर्य का मनोरम दृश्य दिखता है।',
      descriptionGu: 'નખી તળાવ નજીક આવેલું અતિ સુંદર સ્થળ, જ્યાંથી સાંજનો સૂર્યાસ્ત અત્યંત મનોહર દેખાય છે.',
      entryFeeInr: 10.0,
    ),

    // 6. Ambaji Mata Temple (Ambaji)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000006',
      destinationId: 'a0000000-0000-0000-0000-000000000002',
      nameEn: 'Shri Arasuri Ambaji Mata Temple',
      nameHi: 'श्री आरासुरी अंबाजी माता मंदिर',
      nameGu: 'શ્રી આરાસુરી અંબાજી માતા મંદિર',
      category: 'temple',
      latitude: 24.3314,
      longitude: 72.8524,
      openingTime: '07:00:00',
      closingTime: '21:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Pratah Aarti (Morning)',
          nameHi: 'प्रातः आरती',
          nameGu: 'પ્રાતઃ આરતી',
          time: '07:30 - 08:00',
          descriptionEn: 'Daily opening morning aarti with conch sound.',
        ),
        DarshanTiming(
          nameEn: 'Morning Darshan',
          nameHi: 'प्रातः दर्शन',
          nameGu: 'સવારના દર્શન',
          time: '08:00 - 11:30',
          descriptionEn: 'Public holy darshan of Shri Viso Yantra.',
        ),
        DarshanTiming(
          nameEn: 'Madhyahna Rajbhog Aarti',
          nameHi: 'राजभोग आरती',
          nameGu: 'રાજભોગ આરતી',
          time: '12:00 - 12:30',
          descriptionEn: 'Afternoon offering and royal food prasad.',
        ),
        DarshanTiming(
          nameEn: 'Sandhya Aarti (Evening)',
          nameHi: 'संध्या आरती',
          nameGu: 'સાંજની આરતી',
          time: '19:00 - 19:30',
          descriptionEn: 'Grand evening lamp illumination ritual.',
        ),
        DarshanTiming(
          nameEn: 'Ratri Shayan Darshan',
          nameHi: 'शयन दर्शन',
          nameGu: 'શયન દર્શન',
          time: '19:30 - 21:00',
          descriptionEn: 'Concluding daily darshan before sanctum closes.',
        ),
      ],
      stepCount: 15,
      wheelchairAccessible: true,
      ropewayAvailable: false,
      doliAvailable: false,
      dressCodeEn: 'Devotional traditional dress encouraged (dhoti/kurta for men, saree/salwar for women). Footwear outside.',
      dressCodeHi:
          'पारंपरिक वेशभूषा अनिवार्य। जूते-चप्पल मंदिर परिसर से बाहर रखें।',
      dressCodeGu: 'પરંપરાગત પોશાક (પુરુષો માટે ધોતી/કુર્તા, મહિલાઓ માટે સાડી/સલવાર). પગરખાં બહાર રાખવા.',
      photographyRulesEn: 'Cameras and mobile phones are strictly prohibited in the inner mandap.',
      officialPortalUrl: 'https://www.ambajitemple.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'One of the 51 celebrated Shaktipeethas where heart of Goddess Sati fell. Worship is performed at the sacred marble Viso Yantra without idol representation.',
      descriptionHi: '51 महाशक्तिपीठों में से एक प्रमुख पीठ, जहां माता सती का हृदय गिरा था। यहां मूर्ति के स्थान पर श्री वीसा यंत्र की पूजा होती है।',
      descriptionGu: '૫૧ શક્તિપીઠોમાંનું અતિ પવિત્ર મહાશક્તિપીઠ, જ્યાં માતા સતીનું હૃદય પડ્યું હતું. અહીં શ્રી વીસાયંત્રની પૂજા અર્ચના થાય છે.',
      entryFeeInr: 0.0,
    ),

    // 7. Gabbar Hill (Ambaji)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000007',
      destinationId: 'a0000000-0000-0000-0000-000000000002',
      nameEn: 'Gabbar Hill & Shaktipeeth Parikrama',
      nameHi: 'गब्बर पर्वत एवं शक्तिपीठ परिक्रमा',
      nameGu: 'ગબ્બર પર્વત અને ૫૧ શક્તિપીઠ પરિક્રમા',
      category: 'temple',
      latitude: 24.3168,
      longitude: 72.8252,
      openingTime: '06:30:00',
      closingTime: '20:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Akhand Jyot Darshan',
          nameHi: 'अखंड ज्योत दर्शन',
          nameGu: 'અખંડ જ્યોત દર્શન',
          time: '06:30 - 19:30',
          descriptionEn: 'View the eternal flame burning atop Gabbar hill.',
        ),
        DarshanTiming(
          nameEn: 'Light & Sound Show',
          nameHi: 'लाइट एवं साउंड शो',
          nameGu: 'લાઇટ એન્ડ સાઉન્ડ શો',
          time: '19:30 - 20:30',
          descriptionEn:
              '3D projection mapping spectacle depicting Shakti legend.',
        ),
      ],
      stepCount: 999,
      wheelchairAccessible: false,
      ropewayAvailable: true,
      doliAvailable: true,
      dressCodeEn: 'Comfortable trekking attire or traditional pilgrimage dress. Good walking footwear recommended.',
      dressCodeHi: 'सीढ़ियाँ चढ़ने के लिए आरामदायक कपड़े। आरामदायक जूते/चप्पल उपयोगी हैं।',
      dressCodeGu:
          'ચઢાણ માટે આરામદાયક વસ્ત્રો. યોગ્ય પગરખાં પહેરવા સલાહભર્યું છે.',
      photographyRulesEn: 'Allowed on the hill pathways and viewpoints; prohibited inside the summit sanctum.',
      officialPortalUrl: 'https://www.ambajitemple.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1506744038136-46273834b3fb?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Original seat of Goddess Ambaji situated 4 km from temple. Summit reached via 999 steps or modern ropeway (udankhatola) with 51 replicated Shaktipeeth shrines along the base parikrama path.',
      descriptionHi: 'माता अंबाजी का मूल प्राचीन स्थान, जहां अखंड ज्योति प्रज्वलित है। शिखर तक 999 सीढ़ियां या आधुनिक उड़नखटोला (रोपवे) की सुविधा उपलब्ध है।',
      descriptionGu: 'માતા અંબાજીનું મૂળ સ્થાનક, જ્યાં પર્વત પર અખંડ જ્યોત પ્રજ્વલે છે. ૯૯૯ પગથિયાં અથવા આધુનિક રોપવે દ્વારા પહોંચી શકાય છે.',
      entryFeeInr: 0.0,
    ),

    // 8. Koteshwar Mahadev Temple (Ambaji)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000008',
      destinationId: 'a0000000-0000-0000-0000-000000000002',
      nameEn: 'Koteshwar Mahadev Temple',
      nameHi: 'कोटेश्वर महादेव मंदिर',
      nameGu: 'કોટેશ્વર મહાદેવ મંદિર',
      category: 'temple',
      latitude: 24.3752,
      longitude: 72.8711,
      openingTime: '06:00:00',
      closingTime: '18:30:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Morning Jalabhishek',
          nameHi: 'प्रातः जलाभिषेक',
          nameGu: 'સવારનો જલાભિષેક',
          time: '06:30 - 10:30',
          descriptionEn:
              'Pilgrim water offerings at the sacred Saraswati source kund.',
        ),
      ],
      stepCount: 80,
      wheelchairAccessible: false,
      ropewayAvailable: false,
      doliAvailable: false,
      dressCodeEn: 'Traditional devotional wear.',
      dressCodeHi: 'पारंपरिक पूजा वेशभूषा।',
      dressCodeGu: 'પરંપરાગત પૂજા વસ્ત્રો.',
      photographyRulesEn: 'Allowed outside the holy pool and sanctum.',
      officialPortalUrl: 'https://www.ambajitemple.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1596401057633-54a8fe8ef647?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Ancient Shiva temple situated at the origin spring of the Vedic River Saraswati, surrounded by peaceful forest hills 8 km from Ambaji.',
      descriptionHi: 'वैदिक सरस्वती नदी के उद्गम स्थल पर स्थित प्राचीन शिव मंदिर, जो शांत वन वातावरण से घिरा हुआ है।',
      descriptionGu: 'વૈદિક સરસ્વતી નદીના મૂળ ઉદ્ગમ સ્થાને આવેલું પ્રાચીન શિવ મંદિર, અંબાજીથી ૮ કિમી દૂર શાંત વન વચ્ચે સ્થિત છે.',
      entryFeeInr: 0.0,
    ),

    // 9. Mansarovar Kund (Ambaji)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000009',
      destinationId: 'a0000000-0000-0000-0000-000000000002',
      nameEn: 'Mansarovar Kund',
      nameHi: 'मानसरोवर कुंड',
      nameGu: 'માનસરોવર કુંડ',
      category: 'heritage',
      latitude: 24.3331,
      longitude: 72.8542,
      openingTime: '06:00:00',
      closingTime: '19:00:00',
      darshanTimings: [
        DarshanTiming(
          nameEn: 'Holy Dip & Parikrama',
          nameHi: 'पवित्र स्नान एवं परिक्रमा',
          nameGu: 'પવિત્ર સ્નાન અને પરિક્રમા',
          time: '06:00 - 18:00',
          descriptionEn: 'Sacred ablution steps built during 1584 AD.',
        ),
      ],
      stepCount: 20,
      wheelchairAccessible: true,
      ropewayAvailable: false,
      doliAvailable: false,
      dressCodeEn: 'Decent bathing attire or traditional wear.',
      dressCodeHi: 'मर्यादित वेशभूषा।',
      dressCodeGu: 'મર્યાદિત વસ્ત્રો.',
      photographyRulesEn: 'Open photography permitted.',
      officialPortalUrl: 'https://www.ambajitemple.in',
      heroImageUrl: 'https://images.unsplash.com/photo-1600100397608-f010e421d011?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'Sacred rectangular step reservoir behind Ambaji temple built between 1584 and 1594 by Shri Tapodhan Brahmins, featuring stone inscriptions and two ancient temples on its banks.',
      descriptionHi: 'अंबाजी मंदिर के पीछे स्थित 16वीं सदी का पवित्र सरोवर, जिसके तट पर प्राचीन शिलालेख और मंदिर स्थित हैं।',
      descriptionGu: 'અંબાજી મંદિર પાછળ આવેલો ૧૬મી સદીનો ઐતિહાસિક પવિત્ર કુંડ, જેના કિનારે પવિત્ર શિલાલેખો અને મંદિરો આવેલા છે.',
      entryFeeInr: 0.0,
    ),
    // 10. Kashi Vishwanath Temple (Varanasi)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000010',
      destinationId: 'a0000000-0000-0000-0000-000000000003',
      nameEn: 'Kashi Vishwanath Jyotirlinga',
      nameHi: 'श्री काशी विश्वनाथ ज्योतिर्लिंग',
      nameGu: 'શ્રી કાશી વિશ્વનાથ જ્યોતિર્લિંગ',
      category: 'temple',
      latitude: 25.3109,
      longitude: 83.0107,
      openingTime: '03:00:00',
      closingTime: '23:00:00',
      stepCount: 10,
      wheelchairAccessible: true,
      dressCodeEn: 'Traditional Indian attire (Dhoti-Kurta for men, Saree for women for Sparsh Darshan).',
      heroImageUrl: 'https://images.unsplash.com/photo-1561361513-2d000a50f0dc?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The supreme golden shrine of Lord Shiva in the eternal city of Varanasi, connected to the sacred river Ganga via the Kashi Vishwanath Corridor.',
      descriptionHi: 'भगवान शिव का परम पावन ज्योतिर्लिंग और भव्य काशी विश्वनाथ धाम कॉरिडोर।',
      descriptionGu: 'ભગવાન શિવનું પરમ પવિત્ર જ્યોતિર્લિંગ અને ભવ્ય કાશી વિશ્વનાથ કોરિડોર.',
      bestSeason: 'Nov - Feb (Ideal)',
      crowdStatus: 'high',
      entryFeeInr: 0.0,
    ),

    // 11. Shri Ram Janmabhoomi Mandir (Ayodhya)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000011',
      destinationId: 'a0000000-0000-0000-0000-000000000004',
      nameEn: 'Shri Ram Janmabhoomi Mandir',
      nameHi: 'श्री राम जन्मभूमि मंदिर',
      nameGu: 'શ્રી રામ જન્મભૂમિ મંદિર',
      category: 'temple',
      latitude: 26.7956,
      longitude: 82.1943,
      openingTime: '06:30:00',
      closingTime: '21:30:00',
      stepCount: 30,
      wheelchairAccessible: true,
      dressCodeEn: 'Decent traditional attire. Mobile phones kept at security lockers.',
      heroImageUrl: 'https://images.unsplash.com/photo-1620766165457-a8025baa82e0?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The magnificent Nagara-style pink sandstone temple at the sacred birthplace of Maryada Purushottam Shri Ram.',
      descriptionHi: 'प्रभु श्री राम की पावन जन्मभूमि पर नागर शैली में निर्मित भव्य एवं दिव्य राम मंदिर।',
      descriptionGu: 'પ્રભુ શ્રી રામની પવિત્ર જન્મભૂમિ પર બનેલું ભવ્ય અને દિવ્ય રામ મંદિર.',
      bestSeason: 'Oct - Mar (Ideal)',
      crowdStatus: 'high',
      entryFeeInr: 0.0,
    ),

    // 12. Sri Venkateswara Swamy Temple (Tirupati)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000012',
      destinationId: 'a0000000-0000-0000-0000-000000000006',
      nameEn: 'Tirumala Balaji Temple',
      nameHi: 'तिरुमला वेंकटेश्वर स्वामी मंदिर (बालाजी)',
      nameGu: 'તિરુમલા બાલાજી મંદિર',
      category: 'temple',
      latitude: 13.6833,
      longitude: 79.3472,
      openingTime: '03:00:00',
      closingTime: '01:00:00',
      stepCount: 50,
      wheelchairAccessible: true,
      dressCodeEn: 'Strict traditional attire mandatory (Dhoti/Kurta or Saree/Salwar).',
      heroImageUrl: 'https://images.unsplash.com/photo-1544735716-392fe2489ffa?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The world-famous Anandha Nilayam shrine atop Tirumala hills, renowned for laddu prasadam and spiritual bliss.',
      descriptionHi: 'तिरुमला पर्वत पर स्थित विश्वप्रसिद्ध आनंद निलयम और भगवान वेंकटेश्वर का पावन धाम।',
      descriptionGu: 'તિરુમલા પર્વત પર સ્થિત વિશ્વપ્રસિદ્ધ ભગવાન વેંકટેશ્વર સ્વામીનું દિવ્ય ધામ.',
      bestSeason: 'Sep - Feb (Pleasant)',
      crowdStatus: 'high',
      entryFeeInr: 0.0,
    ),

    // 13. Somnath Jyotirlinga (Gujarat)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000013',
      destinationId: 'a0000000-0000-0000-0000-000000000007',
      nameEn: 'Shree Somnath Jyotirlinga',
      nameHi: 'श्री सोमनाथ ज्योतिर्लिंग',
      nameGu: 'શ્રી સોમનાથ જ્યોતિર્લિંગ',
      category: 'temple',
      latitude: 20.8880,
      longitude: 70.4012,
      openingTime: '06:00:00',
      closingTime: '22:00:00',
      stepCount: 20,
      wheelchairAccessible: true,
      dressCodeEn: 'Decent traditional Indian clothing.',
      heroImageUrl: 'https://images.unsplash.com/photo-1582510003544-4d00b7f74220?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The first amongst the twelve holy Aadi Jyotirlingas, gloriously situated on the shore of the Arabian Sea.',
      descriptionHi: 'बारह पावन ज्योतिर्लिंगों में प्रथम ज्योतिर्लिंग, जो अरब सागर के तट पर भव्य रूप से सुशोभित है।',
      descriptionGu: 'બાર પવિત્ર જ્યોતિર્લિંગોમાં પ્રથમ જ્યોતિર્લિંગ, અરબ સાગરના કિનારે ભવ્ય રીતે બિરાજમાન.',
      bestSeason: 'Oct - Mar (Ideal)',
      crowdStatus: 'moderate',
      entryFeeInr: 0.0,
    ),

    // 14. Sri Harmandir Sahib - Golden Temple (Amritsar)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000014',
      destinationId: 'a0000000-0000-0000-0000-000000000009',
      nameEn: 'The Golden Temple (Sri Harmandir Sahib)',
      nameHi: 'स्वर्ण मंदिर (श्री हरमंदिर साहिब)',
      nameGu: 'સુવર્ણ મંદિર (શ્રી હરમંદિર સાહિબ)',
      category: 'heritage',
      latitude: 31.6200,
      longitude: 74.8765,
      openingTime: '00:00:00',
      closingTime: '23:59:59',
      stepCount: 15,
      wheelchairAccessible: true,
      dressCodeEn: 'Head covering mandatory. Clean clothes and bare feet washed at the threshold.',
      heroImageUrl: 'https://images.unsplash.com/photo-1514222134-b57cbb8ce073?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The holiest Gurdwara of Sikhism surrounded by the holy Amrit Sarovar, open to people of all faiths 24/7.',
      descriptionHi: 'सिख धर्म का सर्वोच्च पावन तीर्थ, अमृत सरोवर के मध्य स्थित स्वर्ण मंदिर और अखंड लंगर सेवा।',
      descriptionGu: 'શીખ ધર્મનું પરમ પવિત્ર તીર્થ, અમૃત સરોવર વચ્ચે સ્થિત સુવર્ણ મંદિર.',
      bestSeason: 'Oct - Mar (Comfortable)',
      crowdStatus: 'high',
      entryFeeInr: 0.0,
    ),

    // 15. Virupaksha Temple & Monuments (Hampi)
    AttractionModel(
      id: 'b0000000-0000-0000-0000-000000000015',
      destinationId: 'a0000000-0000-0000-0000-000000000010',
      nameEn: 'Virupaksha Temple & Hampi Ruins',
      nameHi: 'विरूपाक्ष मंदिर एवं हम्पी धरोहर',
      nameGu: 'વિરૂપાક્ષ મંદિર અને હમ્પી સ્મારક',
      category: 'heritage',
      latitude: 15.3350,
      longitude: 76.4600,
      openingTime: '06:00:00',
      closingTime: '18:00:00',
      stepCount: 40,
      wheelchairAccessible: false,
      dressCodeEn: 'Comfortable cotton wear and walking shoes.',
      heroImageUrl: 'https://images.unsplash.com/photo-1600100397608-f010e42e4e75?auto=format&fit=crop&w=1200&q=80',
      descriptionEn: 'The 7th-century active sanctuary of Lord Shiva on the banks of Tungabhadra river amidst ancient Vijayanagara boulder monuments.',
      descriptionHi: 'तुंगभद्रा नदी के तट पर 7वीं शताब्दी का प्राचीन विरूपाक्ष मंदिर एवं ऐतिहासिक खंडहर।',
      descriptionGu: 'તુંગભદ્રા નદીના કિનારે ૭મી સદીનું પ્રાચીન વિરૂપાક્ષ મંદિર અને વિજયનગર સ્મારકો.',
      bestSeason: 'Nov - Feb (Pleasant)',
      crowdStatus: 'low',
      entryFeeInr: 40.0,
    ),
  ];
}
