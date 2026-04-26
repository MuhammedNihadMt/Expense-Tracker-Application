import 'package:expense/models/transaction.dart';
import 'package:expense/screen/barchart.dart';
import 'package:expense/screen/pref_keys.dart';
import 'package:expense/widgets/apptext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class Financialreport extends StatefulWidget {
  const Financialreport({super.key});

  @override
  State<Financialreport> createState() => _FinancialreportState();
}

class _FinancialreportState extends State<Financialreport> {
  Box<Transaction>? box; // Nullable per-user box
  Box? reminderBox;
  String? userKey;

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  Map<DateTime, List<Map<String, dynamic>>> notes = {};

  Future<void> openReminderBox(String uid) async {
    reminderBox = await Hive.openBox('reminders_$uid');

    loadReminders(); // if you created restore logic

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> loadReminders() async {
    final data = reminderBox?.toMap() ?? {};

    notes = {};

    data.forEach((key, value) {
      final dateKey = DateTime.parse(key);

      final list = (value as List).map((e) {
        return {"text": e["text"], "time": e["time"]};
      }).toList();

      notes[dateKey] = list;
    });

    if (!mounted) return; // 🔥 FIX

    setState(() {});
  }

  DateTime _normalizeDate(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  Future<void> requestPermissions() async {
    final androidImplementation = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    await androidImplementation?.requestNotificationsPermission();
    await androidImplementation?.requestExactAlarmsPermission();
  }

  Future<void> _scheduleNotification(DateTime date, String note) async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(PrefKeys.notificationsEnabled) ?? true;

    //  STOP if notifications are OFF
    if (!enabled) return;

    if (date.isBefore(DateTime.now())) return;

    int id = DateTime.now().millisecondsSinceEpoch.remainder(100000);

    print("Scheduling notification at: $date");

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      "Reminder",
      note,
      tz.TZDateTime.from(date, tz.getLocation('Asia/Kolkata')),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'reminder_channel',
          'Reminders',
          channelDescription: 'Reminder notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  @override
  void initState() {
    super.initState();

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    flutterLocalNotificationsPlugin.initialize(settings);

    // ✅ 3. CREATE CHANNEL (PLACE YOUR CODE HERE)
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'reminder_channel',
      'Reminders',
      description: 'Reminder notifications',
      importance: Importance.max,
    );

    final androidPlugin = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    androidPlugin?.createNotificationChannel(channel);

    requestPermissions();

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      userKey = user.uid;
      openUserBox(userKey!);
      openReminderBox(userKey!);
    }

    // Listen for auth changes
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        userKey = user.uid;
        openUserBox(userKey!);
        openReminderBox(userKey!);
      }
    });
  }

  /// Open Hive box per user
  Future<void> openUserBox(String uid) async {
    box = await Hive.openBox<Transaction>('transactions_$uid');
    if (mounted) setState(() {});
  }

  void _showNoteDialog(DateTime date) {
    TextEditingController controller = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Set Reminder"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 📝 Note Input
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      hintText: "Enter your note",
                    ),
                  ),

                  const SizedBox(height: 15),

                  // ⏰ Time Picker Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Time: ${selectedTime.format(context)}"),
                      TextButton(
                        onPressed: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: selectedTime,
                          );

                          if (picked != null) {
                            setStateDialog(() {
                              selectedTime = picked;
                            });
                          }
                        },
                        child: const Text("Select Time"),
                      ),
                    ],
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    DateTime scheduledDate = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    if (scheduledDate.isBefore(DateTime.now())) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Cannot set past time")),
                      );
                      return;
                    }

                    final key = _normalizeDate(scheduledDate);
                    final keyString = key.toIso8601String();

                    // GET EXISTING
                    List existing =
                        reminderBox?.get(keyString, defaultValue: []) ?? [];

                    // ADD NEW ITEM (NOT index replace)
                    existing.add({
                      "text": controller.text,
                      "time": scheduledDate.toIso8601String(),
                    });

                    // SAVE
                    await reminderBox?.put(keyString, existing);

                    await loadReminders();

                    // SCHEDULE NOTIFICATION
                    final prefs = await SharedPreferences.getInstance();
                    final enabled =
                        prefs.getBool(PrefKeys.notificationsEnabled) ?? true;

                    if (enabled) {
                      _scheduleNotification(scheduledDate, controller.text);
                    }

                    Navigator.pop(context);

                    setState(() {});
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showReminders(DateTime date) {
    final key = _normalizeDate(date);
    print(notes.runtimeType);
    // final updatedNotes = notes[key] ?? [];

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            final updatedNotes = notes[key] ?? [];

            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    "Reminders",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  if (updatedNotes.isEmpty)
                    const Text("No reminders for this day"),

                  // 👇 ONLY CHANGE IS HERE (DELETE ADDED)
                  ...updatedNotes.asMap().entries.map((entry) {
                    int index = entry.key;
                    var note = entry.value;

                    return ListTile(
                      leading: const Icon(Icons.notifications),
                      title: Text(note["text"]),

                      // 👇 ALL ACTIONS GO HERE
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blue),
                            onPressed: () {
                              _editReminderDialog(
                                key,
                                index,
                                note,
                                setStateSheet,
                              );
                            },
                          ),

                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              final keyString = key.toIso8601String();

                              List existing =
                                  reminderBox?.get(
                                    keyString,
                                    defaultValue: [],
                                  ) ??
                                  [];

                              existing.removeAt(index);

                              if (existing.isEmpty) {
                                await reminderBox?.delete(keyString);
                              } else {
                                await reminderBox?.put(keyString, existing);
                              }

                              await loadReminders(); // MUST await

                              setStateSheet(() {});
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 10),

                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _showNoteDialog(date);
                    },
                    child: const Text("Add Reminder"),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _editReminderDialog(
    DateTime key,
    int index,
    Map note,
    StateSetter setStateSheet,
  ) {
    TextEditingController controller = TextEditingController(
      text: note["text"],
    );
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(
      DateTime.parse(note["time"] as String),
    );

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Edit Reminder"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 📝 TEXT
                  TextField(controller: controller),

                  const SizedBox(height: 10),

                  // ⏰ TIME EDIT
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Time: ${selectedTime.format(context)}"),
                      TextButton(
                        onPressed: () async {
                          TimeOfDay? picked = await showTimePicker(
                            context: context,
                            initialTime: selectedTime,
                          );

                          if (picked != null) {
                            setStateDialog(() {
                              selectedTime = picked;
                            });
                          }
                        },
                        child: const Text("Change Time"),
                      ),
                    ],
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),

                ElevatedButton(
                  onPressed: () async {
                    DateTime updatedDate = DateTime(
                      key.year,
                      key.month,
                      key.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    final keyString = key.toIso8601String();

                    // ✅ GET EXISTING FROM HIVE (IMPORTANT)
                    List<Map<String, dynamic>> existing =
                        (reminderBox?.get(keyString, defaultValue: []) as List)
                            .map((e) => Map<String, dynamic>.from(e))
                            .toList();

                    // ✅ SAFETY CHECK
                    if (index >= existing.length) return;

                    // ✅ UPDATE IN HIVE LIST
                    existing[index] = {
                      "text": controller.text,
                      "time": updatedDate.toIso8601String(),
                    };

                    // ✅ SAVE BACK TO HIVE
                    await reminderBox?.put(keyString, existing);

                    // ✅ RELOAD FROM HIVE (VERY IMPORTANT)
                    await loadReminders();

                    // 🔔 reschedule notification
                    final prefs = await SharedPreferences.getInstance();
                    final enabled =
                        prefs.getBool(PrefKeys.notificationsEnabled) ?? true;

                    if (enabled) {
                      _scheduleNotification(updatedDate, controller.text);
                    }

                    Navigator.pop(context);

                    setStateSheet(() {});

                    setState(() {});
                  },
                  child: const Text("Save"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (box == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 228, 228, 235),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: const AppText(
          name: 'Financial Report & Reminder',
          color: Colors.white,
          size: 20,
        ),
        backgroundColor: Colors.deepPurple,
        elevation: 5,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(25)),
        ),
      ),
      body: ValueListenableBuilder(
        valueListenable: box!.listenable(),
        builder: (context, Box<Transaction> box, _) {
          final transaction = box.values.toList();
          if (transaction.isEmpty) {
            return const Center(
              child: AppText(name: "No transactions yet", size: 18),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Container(
                  height: 595,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: MangoPieChart(transaction: transaction),
                ),
                const SizedBox(height: 20),

                // 👇 ADD YOUR CALENDAR HERE
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: TableCalendar(
                    firstDay: DateTime.now(),
                    lastDay: DateTime(2100),
                    focusedDay: _focusedDay,

                    selectedDayPredicate: (day) {
                      return isSameDay(_selectedDay, day);
                    },

                    // 👇 SHOW EVENTS (important)
                    eventLoader: (day) {
                      return notes[_normalizeDate(day)]
                              ?.map((e) => e["text"])
                              .toList() ??
                          [];
                    },

                    // 👇 SHOW COUNT ON DATE
                    calendarBuilders: CalendarBuilders(
                      markerBuilder: (context, date, events) {
                        if (events.isEmpty) return null;

                        return Positioned(
                          bottom: 1,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${events.length}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    onDaySelected: (selectedDay, focusedDay) {
                      setState(() {
                        _selectedDay = selectedDay;
                        _focusedDay = focusedDay;
                      });

                      _showReminders(
                        selectedDay,
                      ); // 👈 open list instead of dialog
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
