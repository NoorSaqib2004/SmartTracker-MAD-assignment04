import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/activity_provider.dart';
import '../services/location_service.dart';
import '../widgets/activity_card.dart';

class ActivityHistoryScreen extends StatefulWidget {
  const ActivityHistoryScreen({super.key});

  @override
  State<ActivityHistoryScreen> createState() => _ActivityHistoryScreenState();
}

class _ActivityHistoryScreenState extends State<ActivityHistoryScreen> {
  final TextEditingController _textController = TextEditingController();
  DateTime? _fromDate;
  DateTime? _toDate;
  bool _useMyLocation = false;
  double _selectedRadius = 1.0; // in km
  double? _myLat;
  double? _myLng;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ActivityProvider>(context, listen: false).loadActivities();
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context, bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? (_fromDate ?? DateTime.now()) : (_toDate ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        if (isFrom) {
          _fromDate = picked;
        } else {
          _toDate = picked;
        }
      });
    }
  }

  Future<void> _maybeUseMyLocation() async {
    if (!_useMyLocation) return;
    try {
      final location = await LocationService.getCurrentLocation();
      setState(() {
        _myLat = location.latitude;
        _myLng = location.longitude;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to get location: $e')),
        );
      }
      setState(() {
        _useMyLocation = false;
      });
    }
  }

  void _applySearch() async {
    await _maybeUseMyLocation();

    if (mounted) {
      final provider = Provider.of<ActivityProvider>(context, listen: false);
      await provider.searchActivities(
        text: _textController.text.trim().isEmpty ? null : _textController.text.trim(),
        from: _fromDate,
        to: _toDate,
        lat: _useMyLocation ? _myLat : null,
        lng: _useMyLocation ? _myLng : null,
        radius: _useMyLocation ? _selectedRadius : null,
      );
    }
  }

  void _clearSearch() {
    setState(() {
      _textController.clear();
      _fromDate = null;
      _toDate = null;
      _useMyLocation = false;
      _myLat = null;
      _myLng = null;
      _selectedRadius = 1.0;
    });

    if (mounted) {
      final provider = Provider.of<ActivityProvider>(context, listen: false);
      provider.loadActivities();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ActivityProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text("Activity History")),
      body: Column(
        children: [
          // Advanced Search Panel
          ExpansionPanelList(
            expansionCallback: (panelIndex, isExpanded) {},
            children: [
              ExpansionPanel(
                headerBuilder: (context, isExpanded) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
                    child: Text(
                      'Advanced Search',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                  );
                },
                body: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Text search
                      TextField(
                        controller: _textController,
                        decoration: const InputDecoration(
                          labelText: 'Search by title or ID',
                          hintText: 'e.g., "Morning Run" or activity ID',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Date range
                      const Text(
                        'Date Range',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _selectDate(context, true),
                              child: Text(
                                _fromDate == null
                                    ? 'From'
                                    : 'From: ${_fromDate!.toLocal().toString().split(' ')[0]}',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => _selectDate(context, false),
                              child: Text(
                                _toDate == null
                                    ? 'To'
                                    : 'To: ${_toDate!.toLocal().toString().split(' ')[0]}',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Location-based search
                      const Text(
                        'Location Search',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Checkbox(
                            value: _useMyLocation,
                            onChanged: (val) {
                              setState(() {
                                _useMyLocation = val ?? false;
                              });
                            },
                          ),
                          const Text('Use my location'),
                        ],
                      ),
                      if (_useMyLocation)
                        Padding(
                          padding: const EdgeInsets.only(left: 16.0, top: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Search radius:',
                                style: TextStyle(fontSize: 12),
                              ),
                              DropdownButton<double>(
                                value: _selectedRadius,
                                items: const [
                                  DropdownMenuItem(value: 0.2, child: Text('200 m')),
                                  DropdownMenuItem(value: 0.5, child: Text('500 m')),
                                  DropdownMenuItem(value: 1.0, child: Text('1 km')),
                                  DropdownMenuItem(value: 5.0, child: Text('5 km')),
                                ],
                                onChanged: (val) {
                                  setState(() {
                                    _selectedRadius = val ?? 1.0;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),

                      // Search and Clear buttons
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _applySearch,
                              icon: const Icon(Icons.search),
                              label: const Text('Search'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _clearSearch,
                              icon: const Icon(Icons.clear),
                              label: const Text('Clear'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Activity List
          Expanded(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : provider.activities.isEmpty
                    ? const Center(child: Text('No activities found'))
                    : ListView.builder(
                        itemCount: provider.activities.length,
                        itemBuilder: (context, index) {
                          final activity = provider.activities[index];
                          return ActivityCard(
                            activity: activity,
                            onDelete: () async {
                              await provider.deleteActivity(activity.id);
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
