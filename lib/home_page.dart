import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'tour_api.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final user = FirebaseAuth.instance.currentUser!;

  final Map<String, String> regions = {
    '전체': '',
    '서울': '11',
    '부산': '26',
    '인천': '28',
    '대구': '27',
    '광주': '29',
    '대전': '30',
    '울산': '31',
    '세종': '36',
    '경기': '41',
    '강원': '51',
    '충북': '43',
    '충남': '44',
    '전북': '52',
    '전남': '46',
    '경북': '47',
    '경남': '48',
    '제주': '50',
  };

  String selectedRegion = '전체';
  String keyword = '';
  String error = '';
  bool loading = true;
  int selectedTab = 0;
  int requestId = 0;

  List<Map<String, dynamic>> places = [];

  CollectionReference<Map<String, dynamic>> get favorites =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('favorites');

  @override
  void initState() {
    super.initState();
    loadPlaces();
  }

  Future<void> loadPlaces() async {
    final id = ++requestId;

    setState(() {
      loading = true;
      error = '';
    });

    try {
      final result = await TourApi.fetchPlaces(
        regionCode: regions[selectedRegion] ?? '',
      );

      if (!mounted || id != requestId) return;

      setState(() {
        places = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted || id != requestId) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> toggleFavorite(
    Map<String, dynamic> place,
    bool saved,
  ) async {
    final id = place['contentid'].toString();

    try {
      if (saved) {
        await favorites.doc(id).delete();
      } else {
        await favorites.doc(id).set({
          'contentid': id,
          'title': place['title'] ?? '',
          'addr1': place['addr1'] ?? '',
          'firstimage': place['firstimage'] ?? '',
          'savedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved ? '즐겨찾기를 취소했어요.' : '여행지를 저장했어요!',
          ),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('저장 오류: $e')),
      );
    }
  }

  Widget placeCard(
    Map<String, dynamic> place,
    bool saved,
  ) {
    final title = (place['title'] ?? '').toString();
    final address = (place['addr1'] ?? '').toString();
    final image = (place['firstimage'] ?? '')
        .toString()
        .replaceFirst('http://', 'https://');

    return Card(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (image.isNotEmpty)
                  Image.network(
                    image,
                    webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const ColoredBox(
                      color: Color(0xFFE1EDE6),
                      child: Icon(Icons.landscape, size: 55),
                    ),
                  )
                else
                  const ColoredBox(
                    color: Color(0xFFE1EDE6),
                    child: Icon(Icons.landscape, size: 55),
                  ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      tooltip: saved ? '찜 취소' : '찜하기',
                      onPressed: () =>
                          toggleFavorite(place, saved),
                      icon: Icon(
                        saved
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: saved
                            ? Colors.red
                            : const Color(0xFF26745D),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget placeGrid(
    List<Map<String, dynamic>> list,
    Set<String> savedIds,
  ) {
    if (list.isEmpty) {
      return const Center(
        child: Text('표시할 여행지가 없습니다.'),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate:
          const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 340,
        mainAxisExtent: 240,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
      ),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final place = list[index];

        return placeCard(
          place,
          savedIds.contains(place['contentid'].toString()),
        );
      },
    );
  }

  Widget explorePage(Set<String> savedIds) {
    final filtered = places.where((place) {
      final text =
          '${place['title']} ${place['addr1']}'
              .toLowerCase();

      return text.contains(keyword.toLowerCase());
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          color: const Color(0xFFE1EDE6),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '어디로 떠나볼까요?',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF26745D),
                ),
              ),
              SizedBox(height: 8),
              Text('새로운 여행지를 발견하고 나만의 여행을 계획하세요.'),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: (value) {
              setState(() => keyword = value);
            },
            decoration: InputDecoration(
              hintText: '여행지 이름 또는 주소 검색',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonFormField<String>(
            value: selectedRegion,
            decoration: const InputDecoration(
              labelText: '지역 선택',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
            items: regions.keys.map((region) {
              return DropdownMenuItem(
                value: region,
                child: Text(region),
              );
            }).toList(),
            onChanged: (value) {
              if (value == null) return;

              setState(() => selectedRegion = value);
              loadPlaces();
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '$selectedRegion 여행지 · ${filtered.length}개',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
        ),
        Expanded(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(),
                )
              : error.isNotEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 45,
                              color: Colors.red,
                            ),
                            const SizedBox(height: 12),
                            Text(error),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: loadPlaces,
                              child: const Text('다시 불러오기'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : placeGrid(filtered, savedIds),
        ),
      ],
    );
  }

  Widget profilePage(int count) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get(),
      builder: (context, snapshot) {
        final name = snapshot.data?.data()?['name'] ??
            user.displayName ??
            '여행자';

        return Center(
          child: Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(35),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircleAvatar(
                    radius: 40,
                    child: Icon(Icons.person, size: 45),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    '$name님',
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(user.email ?? ''),
                  const SizedBox(height: 20),
                  Text('저장한 여행지: $count개'),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('로그아웃'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: favorites.snapshots(),
      builder: (context, snapshot) {
        final savedPlaces = snapshot.data?.docs
                .map((doc) => doc.data())
                .toList() ??
            <Map<String, dynamic>>[];

        final savedIds = savedPlaces
            .map((place) => place['contentid'].toString())
            .toSet();

        return Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF26745D),
            foregroundColor: Colors.white,
            title: const Text(
              '여행 ZIP',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            actions: [
              IconButton(
                tooltip: '로그아웃',
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                },
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: snapshot.hasError
              ? Center(
                  child: Text('Firestore 오류: ${snapshot.error}'),
                )
              : selectedTab == 0
                  ? explorePage(savedIds)
                  : selectedTab == 1
                      ? placeGrid(savedPlaces, savedIds)
                      : profilePage(savedPlaces.length),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedTab,
            onDestinationSelected: (index) {
              setState(() => selectedTab = index);
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.explore_outlined),
                selectedIcon: Icon(Icons.explore),
                label: '여행지 탐색',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border),
                selectedIcon: Icon(Icons.favorite),
                label: '찜 보관함',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: '마이페이지',
              ),
            ],
          ),
        );
      },
    );
  }
}