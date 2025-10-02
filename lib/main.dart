import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Reader', 
      debugShowCheckedModeBanner: false,
      home: const MyHomePage(),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const platform = MethodChannel('com.zynex/notifications');
  List<String> notifications = [];
  bool isListening = false;

  @override
  void initState() {
    super.initState();
    setupNotificationListener();
    checkPermissions();
  }

  void setupNotificationListener() {
    platform.setMethodCallHandler((call) async {
      if (call.method == "onNotification") {
        final data = call.arguments as Map;
        final packageName = data['packageName'] ?? 'Unknown';
        final title = data['title'] ?? 'No title';
        final text = data['text'] ?? 'No text';
        final timestamp = data['timestamp'] ?? 0;
        
        // Format the timestamp
        final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
        final timeStr = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
        
        // Create a readable message format
        final String formattedMessage = '[$timeStr] $title: $text';
        
        setState(() {
          notifications.insert(0, formattedMessage);
          // Keep only latest 50 notifications to avoid memory issues
          if (notifications.length > 50) {
            notifications = notifications.take(50).toList();
          }
        });
        
        // Log for debugging
        print('New notification: $formattedMessage');
      }
    });
  }

  Future<void> checkPermissions() async {
    try {
      final bool hasPermission = await platform.invokeMethod(
        'isPermissionGranted',
      );
      setState(() {
        isListening = hasPermission;
      });
    } catch (e) {
      print('Error: $e');
    }
  }

  Future<void> requestPermission() async {
    try {
      await platform.invokeMethod('requestPermission');
      checkPermissions();
    } catch (e) {
      print('Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SMS Notification Reader'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: checkPermissions,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isListening ? Colors.green[100] : Colors.red[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isListening ? Colors.green : Colors.red,
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  isListening ? Icons.notifications_active : Icons.notifications_off,
                  color: isListening ? Colors.green : Colors.red,
                  size: 32,
                ),
                const SizedBox(height: 8),
                Text(
                  isListening ? '✅ Listening for SMS messages' : '❌ Permission needed',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isListening ? Colors.green[800] : Colors.red[800],
                  ),
                ),
                if (!isListening) ...[
                  const SizedBox(height: 8),
                  const Text('Grant notification access to read SMS messages'),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: requestPermission,
                    icon: const Icon(Icons.settings),
                    label: const Text('Grant Permission'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: notifications.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.message_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          isListening 
                            ? 'No messages yet.\nSend yourself an SMS to test!\n(e.g., "20 rupees paid to KFC")'
                            : 'Grant permission to see SMS messages',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        elevation: 2,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue,
                            child: const Icon(Icons.message, color: Colors.white),
                          ),
                          title: Text(
                            notifications[index],
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text('Message ${index + 1}'),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            notifications.clear();
          });
        },
        tooltip: 'Clear messages',
        child: const Icon(Icons.clear),
      ),
    );
  }
}
