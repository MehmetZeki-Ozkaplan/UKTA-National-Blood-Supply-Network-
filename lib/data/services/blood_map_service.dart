import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class DonationPoint {
  final String id;
  final String name;
  final String address;
  final LatLng position;
  final String type;

  DonationPoint({
    required this.id,
    required this.name,
    required this.address,
    required this.position,
    required this.type,
  });
}

class BloodMapService extends StatefulWidget {
  const BloodMapService({Key? key}) : super(key: key);

  @override
  State<BloodMapService> createState() => _BloodMapServiceState();
}

class _BloodMapServiceState extends State<BloodMapService> {
  final MapController _mapController = MapController();

  final List<DonationPoint> _donationPoints = [
    DonationPoint(
      id: '1',
      name: 'İstanbul Kan Bağış Merkezi',
      address: 'Kadıköy, İstanbul',
      position: LatLng(41.0082, 28.9784),
      type: 'Hastane',
    ),
    DonationPoint(
      id: '2',
      name: 'Ankara Kızılay Merkezi',
      address: 'Kızılay, Ankara',
      position: LatLng(39.9334, 32.8597),
      type: 'Kızılay',
    ),
    DonationPoint(
      id: '3',
      name: 'İzmir Kan Merkezi',
      address: 'Konak, İzmir',
      position: LatLng(38.4192, 27.1287),
      type: 'Hastane',
    ),
    DonationPoint(
      id: '4',
      name: 'Bursa Bağış Noktası',
      address: 'Osmangazi, Bursa',
      position: LatLng(40.1826, 29.0665),
      type: 'Hastane',
    ),
    DonationPoint(
      id: '5',
      name: 'Antalya Kan Merkezi',
      address: 'Muratpaşa, Antalya',
      position: LatLng(36.8969, 30.7133),
      type: 'Kızılay',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bağış Noktaları'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: LatLng(39.0, 35.0),
          initialZoom: 6.0,
          minZoom: 5.0,
          maxZoom: 18.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
            subdomains: const ['a', 'b', 'c'],
            userAgentPackageName: 'com.blooddonation.app',
            maxNativeZoom: 17,
            additionalOptions: const {
              'attribution': '© OpenStreetMap contributors',
            },
          ),
          MarkerLayer(
            markers:
                _donationPoints.map((point) {
                  return Marker(
                    point: point.position,
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showDonationPointInfo(context, point),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  );
                }).toList(),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            mini: true,
            backgroundColor: Colors.white,
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom + 1,
              );
            },
            child: const Icon(Icons.add, color: Colors.red),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            mini: true,
            backgroundColor: Colors.white,
            onPressed: () {
              _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom - 1,
              );
            },
            child: const Icon(Icons.remove, color: Colors.red),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            mini: true,
            backgroundColor: Colors.white,
            onPressed: () {
              _mapController.move(LatLng(39.0, 35.0), 6.0);
            },
            child: const Icon(Icons.my_location, color: Colors.red),
          ),
        ],
      ),
    );
  }

  void _showDonationPointInfo(BuildContext context, DonationPoint point) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.favorite,
                      color: Colors.red,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          point.name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          point.type,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: 30),
              Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      point.address,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _mapController.move(point.position, 15.0);
                      },
                      icon: const Icon(Icons.directions),
                      label: const Text('Yol Tarifi'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Randevu sayfasına yönlendiriliyorsunuz...',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.calendar_today),
                      label: const Text('Randevu Al'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
