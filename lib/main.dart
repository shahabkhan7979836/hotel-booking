import 'package:flutter/material.dart';
import 'dart:html' as html;
import 'dart:convert';

void main() {
  loadData();
  final defaultOwners = [
    ('Owner', '1234'),
    ('Owner 2', '5678'),
    ('Owner 3', '9012'),
  ];
  var ownerCount = allUsers.where((user) => user.role == 'Owner').length;
  while (ownerCount < 3) {
    final owner = defaultOwners[ownerCount];
    allUsers.add(UserAccount(name: owner.$1, role: 'Owner', pin: owner.$2));
    ownerCount++;
  }

  saveData();
  for (final user in allUsers) {
    if (user.role == 'Owner') user.isActive = true;
  }
  runApp(const RoseHotelApp());
}

void downloadTextPdf(
  String fileName,
  String title,
  List<String> lines, [
  bool openInNewTab = true,
]) {
  String clean(String text) {
    return text
        .replaceAll(RegExp(r'[^\x20-\x7E]'), '?')
        .replaceAll(r'\', r'\\')
        .replaceAll('(', r'\(')
        .replaceAll(')', r'\)');
  }

  final allLines = [title, '', ...lines];
  final pages = <List<String>>[];
  for (var i = 0; i < allLines.length; i += 30) {
    final end = i + 30 > allLines.length ? allLines.length : i + 30;
    pages.add(allLines.sublist(i, end));
  }
  if (pages.isEmpty) pages.add(['No data']);

  final kids = [
    for (var i = 0; i < pages.length; i++) '${4 + i * 2} 0 R',
  ].join(' ');

  final objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [$kids] /Count ${pages.length} >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Courier>>',
  ];

  for (var i = 0; i < pages.length; i++) {
    final contentObject = 5 + i * 2;
    objects.add(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 842 595]'
      '/Resources << /Font << /F1 3 0 R >> >> '
      '/Contents $contentObject 0 R >>',
    );
    double amountOf(String label) {
      final match = RegExp(
        '$label: Rs\\. (-?[0-9]+)',
      ).firstMatch(lines.join('\n'));
      return double.tryParse(match?.group(1) ?? '0') ?? 0;
    }

    final chartData = <(String, double, String)>[
      ('Advance', amountOf('Advance Received'), '0.1 0.6 0.3'),
      ('Expenses', amountOf('Expenses'), '0.85 0.25 0.2'),
      ('Balance', amountOf('Balance Baki'), '0.95 0.6 0.1'),
    ];
    var maxValue = 1.0;
    for (final item in chartData) {
      if (item.$2 > maxValue) maxValue = item.$2;
    }

    final buffer = StringBuffer();
    if (i == 0) {
      buffer.write('BT /F1 16 Tf 40 555 Td  (${clean(title)}) Tj ET ');
      for (var c = 0; c < chartData.length; c++) {
        final y = 513 - c * 30;
        final width = 320 * chartData[c].$2 / maxValue;
        buffer.write('BT /F1 11 Tf 40 ${y + 3} Td (${chartData[c].$1}) Tj ET ');
        buffer.write(
          '${chartData[c].$3} rg 130 $y ${width.toStringAsFixed(1)} 16 re f ',
        );
        buffer.write(
          'BT /F1 11 Tf ${140 + width} ${y + 3} Td '
          '(Rs. ${chartData[c].$2.toInt()}) Tj ET ',
        );
      }
    }
    buffer.write('0 0 0 rg ');
    buffer.write('BT /F1 8 Tf 20 ${i == 0 ? 405 : 555} Td 11 TL ');
    for (var j = i == 0 ? 2 : 0; j < pages[i].length; j++) {
      buffer.write('(${clean(pages[i][j])}) Tj T* ');
    }
    buffer.write('ET');
    final stream = buffer.toString();
    objects.add('<< /Length ${stream.length} >>\nstream\n$stream\nendstream');
  }

  final pdf = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(pdf.length);
    pdf.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = pdf.length;
  pdf.write('xref\n0 ${objects.length + 1}\n');
  pdf.write('0000000000 65535 f \n');
  for (final offset in offsets) {
    pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  pdf.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF',
  );

  final blob = html.Blob([pdf.toString()], 'application/pdf');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.append(anchor);
  if (openInNewTab) {
    html.window.open(url, '_blank');
  } else {
    anchor.click();
  }
  anchor.remove();
}

void saveData() {
  final data = {
    'ownerNumbers': ownerNumbers,
    'rooms': allRooms
        .map(
          (r) => {
            'number': r.number,
            'type': r.type,
            'price': r.price,
            'imageUrl': r.imageUrl,
          },
        )
        .toList(),
    'guests': allGuests
        .map(
          (g) => {
            'name': g.name,
            'mobile': g.mobile,
            'cnic': g.cnic,
            'roomNumber': g.roomNumber,
            'source': g.source,
            'address': g.address,
            'purpose': g.purpose,
            'checkOut': g.checkOut?.toIso8601String(),
            'checkoutAmount': g.checkoutAmount,
            'nights': g.nights,
            'totalAmount': g.totalAmount,
            'advance': g.advance,
            'checkIn': g.checkIn.toIso8601String(),
            'isCheckedOut': g.isCheckedOut,
          },
        )
        .toList(),
    'users': allUsers
        .map(
          (u) => {
            'name': u.name,
            'role': u.role,
            'pin': u.pin,
            'isActive': u.isActive,
          },
        )
        .toList(),
    'expenses': allExpenses
        .map(
          (e) => {
            'title': e.title,
            'amount': e.amount,
            'date': e.date.toIso8601String(),
          },
        )
        .toList(),
    'ownerExpenses': allOwnerExpenses
        .map(
          (e) => {
            'ownerName': e.ownerName,
            'title': e.title,
            'amount': e.amount,
            'date': e.date.toIso8601String(),
            'addedBy': e.addedBy,
          },
        )
        .toList(),
    'logs': allLogs
        .map(
          (l) => {
            'userName': l.userName,
            'role': l.role,
            'action': l.action,
            'time': l.time.toIso8601String(),
          },
        )
        .toList(),
  };

  html.window.localStorage['rose_hotel_data'] = jsonEncode(data);
}

void loadData() {
  final saved = html.window.localStorage['rose_hotel_data'];
  if (saved == null) return;

  final data = jsonDecode(saved) as Map<String, dynamic>;
  final savedNumbers = data['ownerNumbers'] ?? [];
  for (var i = 0; i < 5 && i < savedNumbers.length; i++) {
    ownerNumbers[i] = savedNumbers[i].toString();
  }
  allRooms.clear();
  for (final r in data['rooms'] ?? []) {
    allRooms.add(
      Room(
        number: r['number'],
        type: r['type'],
        price: r['price'],
        imageUrl: r['imageUrl'] ?? '',
      ),
    );
  }

  allGuests.clear();

  for (final g in data['guests'] ?? []) {
    allGuests.add(
      Guest(
        name: g['name'],
        mobile: g['mobile'],
        cnic: g['cnic'] ?? '',
        roomNumber: g['roomNumber'],
        source: g['source'],
        address: g['address'] ?? '',
        purpose: g['purpose'] ?? '',
        checkOut: g['checkOut'] != null ? DateTime.parse(g['checkOut']) : null,
        checkoutAmount: g['checkoutAmount'] ?? 0,
        nights: g['nights'],
        totalAmount: g['totalAmount'],
        advance: g['advance'],
        checkIn: DateTime.parse(g['checkIn']),
        isCheckedOut: g['isCheckedOut'] ?? false,
      ),
    );
  }

  final users = data['users'] ?? [];
  if (users.isNotEmpty) {
    allUsers.clear();
    for (final u in users) {
      allUsers.add(
        UserAccount(
          name: u['name'],
          role: u['role'],
          pin: u['pin'],
          isActive: u['isActive'] ?? true,
        ),
      );
    }
  }
  allExpenses.clear();
  for (final e in data['expenses'] ?? []) {
    allExpenses.add(
      Expense(
        title: e['title'],
        amount: e['amount'],
        date: DateTime.parse(e['date']),
      ),
    );
  }
  allOwnerExpenses.clear();
  for (final e in data['ownerExpenses'] ?? []) {
    allOwnerExpenses.add(
      OwnerExpense(
        ownerName: e['ownerName'],
        title: e['title'],
        amount: e['amount'],
        date: DateTime.parse(e['date']),
        addedBy: e['addedBy'] ?? '',
      ),
    );
  }
  allLogs.clear();
  for (final l in data['logs'] ?? []) {
    allLogs.add(
      ActivityLog(
        userName: l['userName'],
        role: l['role'],
        action: l['action'],
        time: DateTime.parse(l['time']),
      ),
    );
  }
}

class ActivityLog {
  final String userName;
  final String role;
  final String action;
  final DateTime time;

  ActivityLog({
    required this.userName,
    required this.role,
    required this.action,
    required this.time,
  });
}

final List<ActivityLog> allLogs = [];

void addLog(String action) {
  allLogs.add(
    ActivityLog(
      userName: currentUser?.name ?? 'Unknown',
      role: currentUser?.role ?? '-',
      action: action,
      time: DateTime.now(),
    ),
  );
  saveData();
}

class Room {
  String number;
  String type;
  int price;
  String imageUrl;

  Room({
    required this.number,
    required this.type,
    required this.price,
    this.imageUrl = '',
  });
}

final List<Room> allRooms = [];

final List<UserAccount> allUsers = [
  UserAccount(name: 'Owner', role: 'Owner', pin: '1234'),
];

UserAccount? currentUser;

class Guest {
  String name;
  String mobile;
  String cnic;
  String roomNumber;
  int nights;
  int totalAmount;
  int advance;
  String source;
  DateTime checkIn;
  bool isCheckedOut;
  String address;
  String purpose;
  DateTime? checkOut;
  int checkoutAmount;
  Guest({
    required this.name,
    required this.mobile,
    required this.cnic,
    required this.roomNumber,
    required this.nights,
    required this.totalAmount,
    required this.advance,
    required this.source,
    required this.checkIn,
    this.isCheckedOut = false,
    this.address = '',
    this.purpose = '',
    this.checkOut,
    this.checkoutAmount = 0,
  });

  int get balance => totalAmount - advance;
}

final List<Guest> allGuests = [];
List<String> ownerNumbers = List.filled(5, '');
String recoveryCodeForOwner(UserAccount owner) {
  return html.window.localStorage['rose_owner_recovery'] ?? '';
}

void setRecoveryCodeForOwner(UserAccount owner, String value) {
  html.window.localStorage['rose_owner_recovery'] = value;
}

class Expense {
  String title;
  int amount;
  DateTime date;
  Expense({required this.title, required this.amount, required this.date});
}

final List<Expense> allExpenses = [];

class OwnerExpense {
  String ownerName, title, addedBy;
  int amount;
  DateTime date;
  OwnerExpense({
    required this.ownerName,
    required this.title,
    required this.amount,
    required this.date,
    required this.addedBy,
  });
}

final List<OwnerExpense> allOwnerExpenses = [];

class UserAccount {
  String name;
  String role;
  String pin;
  bool isActive;

  UserAccount({
    required this.name,
    required this.role,
    required this.pin,
    this.isActive = true,
  });
}

final ValueNotifier<bool> darkMode = ValueNotifier(false);

class RoseHotelApp extends StatelessWidget {
  const RoseHotelApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      builder: (context, isDark, _) {
        return MaterialApp(
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF121212),
            cardColor: const Color(0xFF1E1E1E),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFC9A227),
              brightness: Brightness.dark,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF0B3D2E),
              foregroundColor: Colors.white,
            ),
            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Colors.white),
              bodyMedium: TextStyle(color: Colors.white),
              titleLarge: TextStyle(color: Colors.white),
              titleMedium: TextStyle(color: Colors.white),
            ),
            iconTheme: const IconThemeData(color: Colors.white),
            listTileTheme: const ListTileThemeData(
              textColor: Colors.white,
              iconColor: Colors.white,
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFF1E1E1E),
              labelStyle: const TextStyle(color: Colors.white70),
              hintStyle: const TextStyle(color: Colors.white54),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            useMaterial3: true,
          ),
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0B3D2E),
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFF6F1E7),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF0B3D2E),
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
              titleTextStyle: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0B3D2E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            floatingActionButtonTheme: const FloatingActionButtonThemeData(
              backgroundColor: Color(0xFFC9A227),
              foregroundColor: Colors.white,
            ),
          ),
          home: const LoginPage(),
        );
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final pinController = TextEditingController();
  String error = '';

  void login() {
    UserAccount? user;
    for (final account in allUsers) {
      if (account.role == 'Owner') account.isActive = true;
      if (account.pin == pinController.text && account.isActive) {
        user = account;
      }
    }

    if (user != null) {
      currentUser = user;
      addLog('Logged in');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardPage()),
      );
    } else {
      setState(() => error = 'PIN ghalat hai');
    }
  }

  void forgotPin() {
    final recoveryController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    String dialogError = '';
    final owners = allUsers.where((u) => u.role == 'Owner').toList();
    UserAccount selectedOwner = owners.first;
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Owner PIN Bhool Gaya?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<UserAccount>(
                  value: selectedOwner,
                  decoration: const InputDecoration(
                    labelText: 'Konsa Owner hai?',
                    border: OutlineInputBorder(),
                  ),
                  items: owners
                      .map(
                        (owner) => DropdownMenuItem(
                          value: owner,
                          child: Text(owner.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setDialogState(
                    () => selectedOwner = value ?? owners.first,
                  ),
                ),
                const SizedBox(height: 12),
                if (recoveryCodeForOwner(selectedOwner).isEmpty)
                  const Text(
                    'Recovery Code set hi nahi hai.\n\n'
                    'Pehle Owner login karke Access List me '
                    'PIN Badlo wale button se Recovery Code set karo.',
                  )
                else ...[
                  const Text('Apna Recovery Code likho, phir naya PIN rakho.'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: recoveryController,
                    decoration: const InputDecoration(
                      labelText: 'Recovery Code likho',
                      prefixIcon: Icon(Icons.key),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: newController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Naya PIN likho',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Naya PIN dobara likho',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                if (dialogError.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(dialogError, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Band Karo'),
            ),
            if (recoveryCodeForOwner(selectedOwner).isNotEmpty)
              ElevatedButton(
                onPressed: () {
                  if (recoveryController.text.trim() !=
                      recoveryCodeForOwner(selectedOwner)) {
                    setDialogState(
                      () => dialogError = 'Recovery Code ghalat hai.',
                    );
                    return;
                  }
                  if (newController.text.length < 4) {
                    setDialogState(
                      () => dialogError = 'Naya PIN kam se kam 4 number ka ho.',
                    );
                    return;
                  }
                  if (newController.text != confirmController.text) {
                    setDialogState(
                      () => dialogError =
                          'Naya PIN dono jagah ek jaisa nahi hai.',
                    );
                    return;
                  }
                  if (allUsers.any(
                    (u) => u != selectedOwner && u.pin == newController.text,
                  )) {
                    setDialogState(
                      () => dialogError =
                          'Ye PIN pehle se kisi aur ka hai, doosra rakho.',
                    );
                    return;
                  }

                  selectedOwner.pin = newController.text;
                  selectedOwner.isActive = true;
                  saveData();
                  Navigator.pop(context);

                  setState(() {
                    pinController.clear();
                    error = '';
                  });

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'PIN badal gaya. Ab naye PIN se login karo.',
                      ),
                    ),
                  );
                },
                child: const Text('Naya PIN Rakho'),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xff182924),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xffe1b83d), width: 3),
                ),
                child: const Icon(
                  Icons.hotel,
                  size: 56,
                  color: Color(0xFFC9A227),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'ROSE HOTEL',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 3,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white
                      : const Color(0xFF0B3D2E),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Owner / Manager Login',
                style: TextStyle(
                  fontSize: 15,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white70
                      : Colors.black54,
                ),
              ),
              const SizedBox(height: 36),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                obscureText: true,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, letterSpacing: 8),
                onSubmitted: (_) => login(),
                decoration: const InputDecoration(
                  labelText: 'PIN likho',
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(error, style: const TextStyle(color: Colors.red)),
              ],
              ValueListenableBuilder<bool>(
                valueListenable: darkMode,
                builder: (context, isDark, _) => SwitchListTile(
                  title: const Text('Dark Mode'),
                  secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                  value: isDark,
                  onChanged: (value) => darkMode.value = value,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: login,
                  icon: const Icon(Icons.login),
                  label: const Text('Login'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: forgotPin,
                  icon: const Icon(Icons.key),
                  label: const Text('PIN Bhool Gaya? Recovery Code Daalo'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  void openWhatsAppOwners() {
    final controllers = [
      for (final number in ownerNumbers) TextEditingController(text: number),
    ];

    void saveNumbers() {
      for (var i = 0; i < 5; i++) {
        ownerNumbers[i] = controllers[i].text.replaceAll(RegExp(r'[^0-9]'), '');
      }
      saveData();
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Owners WhatsApp'),
        content: SizedBox(
          width: 380,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Number is tarah likho: 923001234567\n'
                  'Report bhejne ke liye saath wala button dabao.',
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < 5; i++) ...[
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controllers[i],
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText: 'Owner ${i + 1} WhatsApp Number',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.send, color: Colors.green),
                        onPressed: () {
                          saveNumbers();
                          final number = ownerNumbers[i];
                          if (number.isEmpty) return;
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          downloadTextPdf(
                            'RoseHotel_Daily_${today.year}-${today.month}-${today.day}.pdf',
                            'ROSE HOTEL - Daily Report ${today.day}/${today.month}/${today.year}',
                            reportLines(
                              today,
                              DateTime(today.year, today.month, today.day + 1),
                            ),
                            false,
                          );
                          final todayGuests = allGuests.where(
                            (g) =>
                                g.checkIn.year == today.year &&
                                g.checkIn.month == today.month &&
                                g.checkIn.day == today.day,
                          );
                          final todayExpenses = allExpenses.where(
                            (e) =>
                                e.date.year == today.year &&
                                e.date.month == today.month &&
                                e.date.day == today.day,
                          );
                          final totalAdvance = todayGuests.fold(
                            0,
                            (sum, g) => sum + g.advance,
                          );
                          final totalExpense = todayExpenses.fold(
                            0,
                            (sum, e) => sum + e.amount,
                          );
                          final todayOwnerExpenses = allOwnerExpenses
                              .where(
                                (e) =>
                                    e.date.year == today.year &&
                                    e.date.month == today.month &&
                                    e.date.day == today.day,
                              )
                              .toList();
                          final ownerNames = <String>{
                            for (final u in allUsers)
                              if (u.role == 'Owner') u.name,
                            for (final e in todayOwnerExpenses) e.ownerName,
                          };
                          final ownerExpenseLines = <String>[];
                          for (final ownerName in ownerNames) {
                            final list = todayOwnerExpenses
                                .where((e) => e.ownerName == ownerName)
                                .toList();
                            final total = list.fold(
                              0,
                              (sum, e) => sum + e.amount,
                            );
                            ownerExpenseLines.add('*$ownerName: Rs. $total*');
                            if (list.isEmpty) {
                              ownerExpenseLines.add('  Koi kharcha nahi');
                            }
                            for (final e in list) {
                              ownerExpenseLines.add(
                                '  ${e.title} - Rs. ${e.amount}',
                              );
                            }
                            ownerExpenseLines.add('');
                          }
                          final report = [
                            '*ROSE HOTEL - Daily Report ${today.day}/${today.month}/${today.year}*',
                            '',
                            'Guests: ${todayGuests.length}',
                            'Advance Received: Rs. $totalAdvance',
                            'Expenses: Rs. $totalExpense',
                            'Net: Rs. ${totalAdvance - totalExpense}',
                            '',
                            '*--- GUESTS ---*',
                            if (todayGuests.isEmpty) 'No guests',
                            for (final g in todayGuests) ...[
                              '*${g.name}* - Room ${g.roomNumber}',
                              'CNIC: ${g.cnic}',
                              'Mobile: ${g.mobile}',
                              'Address / Kahan se aaya: ${g.address}',
                              'Kis kaam ke liye aaya: ${g.purpose}',
                              'Total Rs. ${g.totalAmount} - Advance Rs. ${g.advance} - Balance Rs. ${g.balance}',
                              '',
                            ],
                            '*--- OWNER KHARCHA ---*',
                            ...ownerExpenseLines,
                          ].join('\n');
                          html.window.open(
                            'https://wa.me/$number?text=${Uri.encodeComponent(report)}',
                            '_blank',
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Band Karo'),
          ),
          ElevatedButton(
            onPressed: () {
              saveNumbers();
              Navigator.pop(context);
            },
            child: const Text('Number Save Karo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = currentUser?.role ?? 'Reception';

    final allPages = [
      (0, 'Rooms Add / Edit', Icons.bedroom_parent),
      (1, 'Reception Entry', Icons.edit_note),
      (2, 'Guest Records', Icons.people),
      (3, 'Room Status', Icons.meeting_room),
      (4, 'Daily Report', Icons.today),
      (5, 'Weekly Report', Icons.bar_chart),
      (6, 'Monthly Report', Icons.calendar_month),
      (7, 'Access List', Icons.admin_panel_settings),
      (8, 'Activity Log', Icons.history),
      (9, 'Expenses', Icons.receipt_long),
      (10, 'Owner Kharcha', Icons.account_balance_wallet),
    ];

    final pages = allPages.where((page) {
      if (role == 'Owner') return true;
      if (role == 'Manager') return page.$1 != 7 && page.$1 != 8;
      return page.$1 == 1 || page.$1 == 2 || page.$1 == 3;
    }).toList();
    final now = DateTime.now();
    final todayGuests = allGuests.where(
      (g) =>
          g.checkIn.year == now.year &&
          g.checkIn.month == now.month &&
          g.checkIn.day == now.day,
    );
    final todayAdvance = todayGuests.fold(0, (sum, g) => sum + g.advance);
    final pendingBalance = allGuests
        .where((g) => !g.isCheckedOut)
        .fold(0, (sum, g) => sum + g.balance);
    final occupiedRooms = allRooms
        .where(
          (room) => allGuests.any(
            (g) => g.roomNumber == room.number && !g.isCheckedOut,
          ),
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Rose Hotel - ${currentUser?.name ?? ''} ($role)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              addLog('Logged out');
              currentUser = null;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.message),
            onPressed: openWhatsAppOwners,
          ),
          IconButton(
            icon: const Icon(Icons.date_range),
            onPressed: () {
              final now = DateTime.now();
              final yesterday = DateTime(now.year, now.month, now.day - 1);
              downloadTextPdf(
                'RoseHotel_Daily_${yesterday.year}-${yesterday.month}-${yesterday.day}.pdf',
                'ROSE HOTEL - Daily Report ${yesterday.day}/${yesterday.month}/${yesterday.year}',
                reportLines(
                  yesterday,
                  DateTime(yesterday.year, yesterday.month, yesterday.day + 1),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: () {
              final now = DateTime.now();
              downloadTextPdf(
                'RoseHotel_Monthly_${now.year}-${now.month}.pdf',
                'ROSE HOTEL - Monthly Report ${now.month}/${now.year}',
                reportLines(
                  DateTime(now.year, now.month, 1),
                  DateTime(now.year, now.month + 1, 1),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          if (role != 'Reception')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Card(
                color: const Color(0xFF0B3D2E),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text(
                            'Occupied',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            '$occupiedRooms/${allRooms.length}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text(
                            'Aaj Advance',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            'Rs. $todayAdvance',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Text(
                            'Balance Baki',
                            style: TextStyle(color: Colors.white70),
                          ),
                          Text(
                            'Rs. $pendingBalance',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
              ),
              itemCount: pages.length,
              itemBuilder: (context, index) {
                final page = pages[index];
                final pageIndex = page.$1;

                return Card(
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => pageIndex == 0
                              ? const RoomsPage()
                              : pageIndex == 1
                              ? const ReceptionPage()
                              : pageIndex == 2
                              ? const GuestRecordsPage()
                              : pageIndex == 3
                              ? const RoomStatusPage()
                              : pageIndex == 4
                              ? const ReportsPage(initialTab: 0)
                              : pageIndex == 5
                              ? const ReportsPage(initialTab: 1)
                              : pageIndex == 6
                              ? const ReportsPage(initialTab: 2)
                              : pageIndex == 7
                              ? const AccessListPage()
                              : pageIndex == 8
                              ? const ActivityLogPage()
                              : pageIndex == 9
                              ? const ExpensesPage()
                              : const OwnerExpensesPage(),
                        ),
                      );
                      setState(() {});
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const [
                              Color(0xFF0B3D2E),
                              Color(0xFF1565C0),
                              Color(0xFF6A1B9A),
                              Color(0xFF00838F),
                              Color(0xFFEF6C00),
                              Color(0xFFAD1457),
                              Color(0xFF4527A0),
                              Color(0xFF37474F),
                              Color(0xFF5D4037),
                              Color(0xFFC62828),
                              Color(0xFF00695C),
                            ][pageIndex],
                          ),
                          child: Icon(page.$3, size: 34, color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color:
                                Theme.of(context).brightness == Brightness.dark
                                ? Colors.white
                                : const Color(0xFF0B3D2E),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyPage extends StatelessWidget {
  final String title;
  const EmptyPage({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          '$title\nYe page agle step me banega.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}

class RoomsPage extends StatefulWidget {
  const RoomsPage({super.key});

  @override
  State<RoomsPage> createState() => _RoomsPageState();
}

class _RoomsPageState extends State<RoomsPage> {
  void openForm({Room? room, int? index}) {
    final numberController = TextEditingController(text: room?.number ?? '');
    final typeController = TextEditingController(text: room?.type ?? '');
    final priceController = TextEditingController(
      text: room?.price.toString() ?? '',
    );
    final imageController = TextEditingController(text: room?.imageUrl ?? '');

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(room == null ? 'Add Room' : 'Edit Room'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numberController,
                decoration: const InputDecoration(
                  labelText: 'Room Number',
                  hintText: '101',
                ),
              ),
              TextField(
                controller: typeController,
                decoration: const InputDecoration(
                  labelText: 'Room Type',
                  hintText: 'Deluxe Double Bed',
                ),
              ),
              TextField(
                controller: priceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Price Per Night (Rs.)',
                  hintText: '8000',
                ),
              ),
              TextField(
                controller: imageController,
                decoration: const InputDecoration(
                  labelText: 'Photo Link (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final price = int.tryParse(priceController.text) ?? 0;
              if (numberController.text.isEmpty || price == 0) return;

              setState(() {
                final newRoom = Room(
                  number: numberController.text,
                  type: typeController.text,
                  price: price,
                  imageUrl: imageController.text,
                );

                if (index == null) {
                  allRooms.add(newRoom);
                } else {
                  allRooms[index] = newRoom;
                }
              });
              saveData();
              addLog(
                room == null
                    ? 'Added Room ${numberController.text}'
                    : 'Edited Room ${numberController.text}',
              );
              Navigator.pop(context);
            },
            child: Text(room == null ? 'Add Room' : 'Save Changes'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Rooms (${allRooms.length}/100)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: allRooms.length >= 100 ? null : () => openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Room'),
      ),
      body: allRooms.isEmpty
          ? const Center(
              child: Text(
                'No rooms added yet.\nTap Add Room to add your first room.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: allRooms.length,
              itemBuilder: (context, index) {
                final room = allRooms[index];

                return Card(
                  child: ListTile(
                    leading: room.imageUrl.isEmpty
                        ? const Icon(Icons.bedroom_parent, size: 38)
                        : Image.network(
                            room.imageUrl,
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                    title: Text('Room ${room.number}'),
                    subtitle: Text('${room.type}\nRs. ${room.price} per night'),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => openForm(room: room, index: index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            final deletedRoom = allRooms[index];
                            setState(() => allRooms.removeAt(index));
                            addLog('Deleted Room ${deletedRoom.number}');
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class ReceptionPage extends StatefulWidget {
  const ReceptionPage({super.key});

  @override
  State<ReceptionPage> createState() => _ReceptionPageState();
}

class _ReceptionPageState extends State<ReceptionPage> {
  final nameController = TextEditingController();
  final mobileController = TextEditingController();
  final cnicController = TextEditingController();
  final addressController = TextEditingController();
  final purposeController = TextEditingController();
  final nightsController = TextEditingController(text: '1');
  final advanceController = TextEditingController(text: '0');
  Room? selectedRoom;
  String message = '';

  int get nights => int.tryParse(nightsController.text) ?? 0;
  int get advance => int.tryParse(advanceController.text) ?? 0;
  int get total => (selectedRoom?.price ?? 0) * nights;

  void saveEntry() {
    if (nameController.text.isEmpty ||
        mobileController.text.isEmpty ||
        addressController.text.isEmpty ||
        purposeController.text.isEmpty ||
        selectedRoom == null ||
        nights == 0) {
      setState(
        () =>
            message = 'Name, mobile, address, kaam, room aur nights sab likho.',
      );
      return;
    }
    if (advance > total) {
      setState(() => message = 'Advance total se zyada nahi ho sakta.');
      return;
    }
    allGuests.add(
      Guest(
        name: nameController.text,
        mobile: mobileController.text,
        cnic: cnicController.text,
        roomNumber: selectedRoom!.number,
        nights: nights,
        totalAmount: total,
        advance: advance,
        source: 'Reception',
        address: addressController.text,
        purpose: purposeController.text,
        checkIn: DateTime.now(),
      ),
    );
    addLog(
      'Guest check-in: ${nameController.text}, Room ${selectedRoom!.number}',
    );
    setState(() {
      message = 'Entry saved successfully.';
      nameController.clear();
      mobileController.clear();
      cnicController.clear();
      addressController.clear();
      purposeController.clear();
      nightsController.text = '1';
      advanceController.text = '0';
      selectedRoom = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (allRooms.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Reception Entry')),
        body: const Center(
          child: Text(
            'No rooms available.\nPlease add rooms first from Rooms Add / Edit.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 17),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Reception Entry')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(
              labelText: 'Guest Name',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: mobileController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Mobile Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: cnicController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'CNIC Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: addressController,
            decoration: const InputDecoration(
              labelText: 'Address / Kahan se aaya hai',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: purposeController,
            decoration: const InputDecoration(
              labelText: 'Kis kaam ke liye aaya hai',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<Room>(
            value: selectedRoom,
            decoration: const InputDecoration(
              labelText: 'Select Room',
              border: OutlineInputBorder(),
            ),
            items: allRooms
                .where(
                  (room) => !allGuests.any(
                    (g) => g.roomNumber == room.number && !g.isCheckedOut,
                  ),
                )
                .map(
                  (room) => DropdownMenuItem(
                    value: room,
                    child: Text(
                      'Room ${room.number} - ${room.type} - Rs. ${room.price}',
                    ),
                  ),
                )
                .toList(),
            onChanged: (room) => setState(() => selectedRoom = room),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: nightsController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Number of Nights',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: advanceController,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Advance Paid (Rs.)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [const Text('Total Amount'), Text('Rs. $total')],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Advance Paid'),
                      Text('Rs. $advance'),
                    ],
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Balance',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Rs. ${total - advance}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: saveEntry,
              child: const Text('Save Entry'),
            ),
          ),
        ],
      ),
    );
  }
}

class GuestRecordsPage extends StatefulWidget {
  const GuestRecordsPage({super.key});

  @override
  State<GuestRecordsPage> createState() => _GuestRecordsPageState();
}

class _GuestRecordsPageState extends State<GuestRecordsPage> {
  String search = '';

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  void editGuest(Guest guest) {
    final nameController = TextEditingController(text: guest.name);
    final mobileController = TextEditingController(text: guest.mobile);
    final cnicController = TextEditingController(text: guest.cnic);
    final addressController = TextEditingController(text: guest.address);
    final purposeController = TextEditingController(text: guest.purpose);
    final nightsController = TextEditingController(
      text: guest.nights.toString(),
    );
    final totalController = TextEditingController(
      text: guest.totalAmount.toString(),
    );
    final advanceController = TextEditingController(
      text: guest.advance.toString(),
    );
    String selectedRoomNumber = guest.roomNumber;
    String error = '';

    // Khali room + is guest ka apna room
    final availableRooms = allRooms.where((room) {
      if (room.number == guest.roomNumber) return true;
      return !allGuests.any(
        (g) => g.roomNumber == room.number && !g.isCheckedOut && g != guest,
      );
    }).toList();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Entry Theek Karo - ${guest.name}'),
          content: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Guest Name'),
                  ),
                  TextField(
                    controller: mobileController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number',
                    ),
                  ),
                  TextField(
                    controller: cnicController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'CNIC Number'),
                  ),
                  TextField(
                    controller: addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address / Kahan se aaya hai',
                    ),
                  ),
                  TextField(
                    controller: purposeController,
                    decoration: const InputDecoration(
                      labelText: 'Kis kaam ke liye aaya hai',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value:
                        availableRooms.any(
                          (r) => r.number == selectedRoomNumber,
                        )
                        ? selectedRoomNumber
                        : null,
                    decoration: const InputDecoration(labelText: 'Room badlo'),
                    items: availableRooms
                        .map(
                          (room) => DropdownMenuItem(
                            value: room.number,
                            child: Text(
                              'Room ${room.number} - ${room.type} - Rs. ${room.price}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setDialogState(
                      () => selectedRoomNumber = value ?? guest.roomNumber,
                    ),
                  ),
                  TextField(
                    controller: nightsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Number of Nights',
                    ),
                  ),
                  TextField(
                    controller: totalController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Total Amount (Rs.)',
                    ),
                  ),
                  TextField(
                    controller: advanceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Advance Paid (Rs.)',
                    ),
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(error, style: const TextStyle(color: Colors.red)),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final nights = int.tryParse(nightsController.text) ?? 0;
                final total = int.tryParse(totalController.text) ?? 0;
                final advance = int.tryParse(advanceController.text) ?? 0;

                if (nameController.text.trim().isEmpty ||
                    mobileController.text.trim().isEmpty ||
                    nights == 0) {
                  setDialogState(
                    () => error = 'Name, mobile aur nights lazmi hain.',
                  );
                  return;
                }
                if (advance > total) {
                  setDialogState(
                    () => error = 'Advance total se zyada nahi ho sakta.',
                  );
                  return;
                }

                final oldInfo =
                    '${guest.name}, Room ${guest.roomNumber}, Total Rs. ${guest.totalAmount}';

                setState(() {
                  guest.name = nameController.text.trim();
                  guest.mobile = mobileController.text.trim();
                  guest.cnic = cnicController.text.trim();
                  guest.address = addressController.text.trim();
                  guest.purpose = purposeController.text.trim();
                  guest.roomNumber = selectedRoomNumber;
                  guest.nights = nights;
                  guest.totalAmount = total;
                  guest.advance = advance;
                });

                addLog(
                  'Entry edit ki: pehle [$oldInfo] ab '
                  '[${guest.name}, Room ${guest.roomNumber}, Total Rs. ${guest.totalAmount}, Advance Rs. ${guest.advance}]',
                );
                Navigator.pop(context);
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void deleteGuest(Guest guest) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Entry Delete Karo?'),
        content: Text(
          '${guest.name} - Room ${guest.roomNumber}\n'
          'Mobile: ${guest.mobile}\n'
          'Total: Rs. ${guest.totalAmount}\n\n'
          'Ye entry hamesha ke liye delete ho jayegi. Pakka delete karna hai?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Nahi, Rehne Do'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() => allGuests.remove(guest));
              addLog(
                'Entry delete ki: ${guest.name}, Room ${guest.roomNumber}, '
                'Mobile ${guest.mobile}, Total Rs. ${guest.totalAmount}',
              );
              Navigator.pop(context);
            },
            child: const Text('Haan, Delete Karo'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guests = allGuests
        .where((guest) {
          final text = search.toLowerCase();
          return guest.name.toLowerCase().contains(text) ||
              guest.mobile.contains(text) ||
              guest.cnic.contains(text) ||
              guest.address.toLowerCase().contains(text) ||
              guest.roomNumber.contains(text);
        })
        .toList()
        .reversed
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Guest Records (${allGuests.length})')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: TextField(
              onChanged: (value) => setState(() => search = value),
              decoration: const InputDecoration(
                labelText: 'Search by name, mobile or room',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: guests.isEmpty
                ? const Center(
                    child: Text(
                      'No guest records found.',
                      style: TextStyle(fontSize: 17),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    itemCount: guests.length,
                    itemBuilder: (context, index) {
                      final guest = guests[index];

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      guest.name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Chip(label: Text(guest.source)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Room: ${guest.roomNumber}'),
                              Text('Mobile: ${guest.mobile}'),
                              if (guest.cnic.isNotEmpty)
                                Text('CNIC: ${guest.cnic}'),
                              if (guest.address.isNotEmpty)
                                Text('Address: ${guest.address}'),
                              if (guest.purpose.isNotEmpty)
                                Text('Kaam: ${guest.purpose}'),
                              Text('Check-in: ${formatDate(guest.checkIn)}'),
                              Text('Nights: ${guest.nights}'),
                              const Divider(),
                              Text('Total: Rs. ${guest.totalAmount}'),
                              Text('Advance: Rs. ${guest.advance}'),
                              Text(
                                'Balance: Rs. ${guest.balance}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: guest.balance > 0
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ),
                              const SizedBox(height: 10),

                              // Edit aur Delete button - sirf Owner aur Manager ko
                              if ((currentUser?.role ?? '') != 'Reception') ...[
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => editGuest(guest),
                                        icon: const Icon(Icons.edit),
                                        label: const Text('Edit / Replace'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => deleteGuest(guest),
                                        icon: const Icon(
                                          Icons.delete,
                                          color: Colors.red,
                                        ),
                                        label: const Text(
                                          'Delete',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              const SizedBox(height: 8),

                              if (!guest.isCheckedOut) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () {
                                      final room = allRooms.firstWhere(
                                        (r) => r.number == guest.roomNumber,
                                        orElse: () => Room(
                                          number: guest.roomNumber,
                                          type: '',
                                          price: 0,
                                        ),
                                      );
                                      setState(() {
                                        guest.nights += 1;
                                        guest.totalAmount += room.price;
                                      });
                                      addLog(
                                        'Stay extended: ${guest.name}, Room ${guest.roomNumber}, +1 night Rs. ${room.price}',
                                      );
                                    },
                                    icon: const Icon(Icons.add_circle_outline),
                                    label: const Text('+1 Night Barhao'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              if (guest.isCheckedOut)
                                const Chip(
                                  avatar: Icon(Icons.check, size: 18),
                                  label: Text('Checked Out'),
                                )
                              else
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      final amountController =
                                          TextEditingController(
                                            text: guest.balance.toString(),
                                          );
                                      showDialog(
                                        context: context,
                                        builder: (_) => AlertDialog(
                                          title: Text(
                                            'Check Out - ${guest.name}',
                                          ),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                'Balance lena hai: Rs. ${guest.balance}',
                                              ),
                                              const SizedBox(height: 12),
                                              TextField(
                                                controller: amountController,
                                                keyboardType:
                                                    TextInputType.number,
                                                decoration: const InputDecoration(
                                                  labelText:
                                                      'Amount Received (Rs.)',
                                                  border: OutlineInputBorder(),
                                                ),
                                              ),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context),
                                              child: const Text('Cancel'),
                                            ),
                                            ElevatedButton(
                                              onPressed: () {
                                                final received =
                                                    int.tryParse(
                                                      amountController.text,
                                                    ) ??
                                                    0;
                                                guest.checkOut = DateTime.now();
                                                guest.checkoutAmount = received;
                                                setState(() {
                                                  guest.advance += received;
                                                  guest.isCheckedOut = true;
                                                });
                                                addLog(
                                                  'Guest check-out: ${guest.name}, Room ${guest.roomNumber}, Received Rs. $received',
                                                );
                                                Navigator.pop(context);
                                              },
                                              child: const Text(
                                                'Confirm Check Out',
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.logout),
                                    label: const Text('Check Out'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class RoomStatusPage extends StatefulWidget {
  const RoomStatusPage({super.key});

  @override
  State<RoomStatusPage> createState() => _RoomStatusPageState();
}

class _RoomStatusPageState extends State<RoomStatusPage> {
  String search = '';
  String filter = 'All'; // All, Vacant, Occupied
  String selectedType = 'All Types';

  Guest? guestInRoom(String roomNumber) {
    for (final guest in allGuests.reversed) {
      if (guest.roomNumber == roomNumber && !guest.isCheckedOut) {
        return guest;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final occupied = allRooms
        .where((room) => guestInRoom(room.number) != null)
        .length;
    final vacant = allRooms.length - occupied;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Room types ki list, khud ban jayegi jo type tum ne add kiye hain
    final types = <String>{'All Types'};
    for (final room in allRooms) {
      if (room.type.trim().isNotEmpty) types.add(room.type.trim());
    }
    if (!types.contains(selectedType)) selectedType = 'All Types';

    // Search + filter lagao
    final rooms = allRooms.where((room) {
      final isOccupied = guestInRoom(room.number) != null;
      final guest = guestInRoom(room.number);
      final text = search.toLowerCase().trim();

      final matchSearch =
          text.isEmpty ||
          room.number.toLowerCase().contains(text) ||
          room.type.toLowerCase().contains(text) ||
          (guest?.name.toLowerCase().contains(text) ?? false);

      final matchFilter =
          filter == 'All' ||
          (filter == 'Vacant' && !isOccupied) ||
          (filter == 'Occupied' && isOccupied);

      final matchType =
          selectedType == 'All Types' || room.type.trim() == selectedType;

      return matchSearch && matchFilter && matchType;
    }).toList();

    final vacantInResult = rooms
        .where((room) => guestInRoom(room.number) == null)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Text('Rooms • Occupied: $occupied • Vacant: $vacant'),
      ),
      body: allRooms.isEmpty
          ? const Center(
              child: Text(
                'No rooms added yet.\nPlease add rooms first from Rooms Add / Edit.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Card(
                          color: isDark
                              ? const Color(0xFF123524)
                              : Colors.green.shade100,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                const Text('Vacant'),
                                Text(
                                  '$vacant',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Card(
                          color: isDark
                              ? const Color(0xFF3A1717)
                              : Colors.red.shade100,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                const Text('Occupied'),
                                Text(
                                  '$occupied',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: [
                                const Text('Total'),
                                Text(
                                  '${allRooms.length}',
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Search box
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: TextField(
                    onChanged: (value) => setState(() => search = value),
                    decoration: const InputDecoration(
                      labelText: 'Search room number ya type',
                      hintText: '101, Deluxe, Double Bed...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),

                // Type select karo
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Room Type select karo',
                      border: OutlineInputBorder(),
                    ),
                    items: types
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => selectedType = value ?? 'All Types'),
                  ),
                ),

                // Sab / Khali / Bhare hue button
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  child: Row(
                    children: [
                      for (final item in [
                        ('All', 'Sab Rooms'),
                        ('Vacant', 'Khali'),
                        ('Occupied', 'Bhare Hue'),
                      ])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ElevatedButton(
                              onPressed: () => setState(() => filter = item.$1),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: filter == item.$1
                                    ? const Color(0xFFC9A227)
                                    : const Color(0xFF0B3D2E),
                              ),
                              child: Text(item.$2),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Milay: ${rooms.length} room, in me khali: $vacantInResult',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                Expanded(
                  child: rooms.isEmpty
                      ? const Center(
                          child: Text(
                            'Is search me koi room nahi mila.',
                            style: TextStyle(fontSize: 17),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                          itemCount: rooms.length,
                          itemBuilder: (context, index) {
                            final room = rooms[index];
                            final guest = guestInRoom(room.number);
                            final isOccupied = guest != null;

                            return Card(
                              color: isDark
                                  ? (isOccupied
                                        ? const Color(0xFF3A1717)
                                        : const Color(0xFF123524))
                                  : (isOccupied
                                        ? Colors.red.shade50
                                        : Colors.green.shade50),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.bedroom_parent,
                                      size: 38,
                                      color: isOccupied
                                          ? Colors.red
                                          : Colors.green,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Room ${room.number}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      room.type,
                                      textAlign: TextAlign.center,
                                    ),
                                    Text('Rs. ${room.price}'),
                                    const SizedBox(height: 6),
                                    Chip(
                                      label: Text(
                                        isOccupied ? 'Occupied' : 'Vacant',
                                        style: const TextStyle(
                                          color: Colors.black,
                                        ),
                                      ),
                                      backgroundColor: isOccupied
                                          ? Colors.red.shade100
                                          : Colors.green.shade100,
                                    ),
                                    if (isOccupied) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        guest.name,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text('Balance: Rs. ${guest.balance}'),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}

class ReportsPage extends StatefulWidget {
  final int initialTab;
  const ReportsPage({super.key, required this.initialTab});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late int tab = widget.initialTab;
  final titles = ['Daily Report', 'Weekly Report', 'Monthly Report'];

  bool inPeriod(Guest guest) {
    final now = DateTime.now();
    final date = guest.checkIn;

    if (tab == 0) {
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }
    if (tab == 1) {
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));
      final end = start.add(const Duration(days: 7));
      return !date.isBefore(start) && date.isBefore(end);
    }
    return date.year == now.year && date.month == now.month;
  }

  bool checkoutInPeriod(Guest guest) {
    if (guest.checkOut == null) return false;
    final now = DateTime.now();
    final date = guest.checkOut!;
    if (tab == 0) {
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }
    if (tab == 1) {
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));
      final end = start.add(const Duration(days: 7));
      return !date.isBefore(start) && date.isBefore(end);
    }
    return date.year == now.year && date.month == now.month;
  }

  bool expenseInPeriod(Expense expense) {
    final now = DateTime.now();
    final date = expense.date;
    if (tab == 0) {
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }
    if (tab == 1) {
      final start = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: now.weekday - 1));
      final end = start.add(const Duration(days: 7));
      return !date.isBefore(start) && date.isBefore(end);
    }
    return date.year == now.year && date.month == now.month;
  }

  String clean(String value) => '"${value.replaceAll('"', '""')}"';

  void downloadCsv(List<Guest> guests) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Date,Guest Name,Mobile,CNIC,Address / Kahan se aaya,Kis kaam ke liye aaya,Room,Nights,Total,Advance,Balance,Source,Status',
    );

    for (final guest in guests) {
      buffer.writeln(
        [
          clean(
            '${guest.checkIn.day}/${guest.checkIn.month}/${guest.checkIn.year}',
          ),
          clean(guest.name),
          clean(guest.mobile),
          clean(guest.cnic),
          clean(guest.address),
          clean(guest.purpose),
          clean(guest.roomNumber),
          guest.nights,
          guest.totalAmount,
          guest.advance,
          guest.balance,
          clean(guest.source),
          clean(guest.isCheckedOut ? 'Checked Out' : 'Staying'),
        ].join(','),
      );
    }

    final total = guests.fold(0, (sum, g) => sum + g.totalAmount);
    final advance = guests.fold(0, (sum, g) => sum + g.advance);
    final balance = guests.fold(0, (sum, g) => sum + g.balance);
    buffer.writeln(',,,,,,,TOTAL,$total,$advance,$balance,,');

    final blob = html.Blob([buffer.toString()], 'text/csv');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final fileName =
        'rose-hotel-${titles[tab].toLowerCase().replaceAll(' ', '-')}.csv';

    html.AnchorElement(href: url)
      ..setAttribute('download', fileName)
      ..click();

    html.Url.revokeObjectUrl(url);
  }

  @override
  Widget build(BuildContext context) {
    final guests = allGuests.where(inPeriod).toList().reversed.toList();
    final total = guests.fold(0, (sum, g) => sum + g.totalAmount);
    final advance = guests.fold(0, (sum, g) => sum + g.advance);
    final balance = guests.fold(0, (sum, g) => sum + g.balance);
    final checkoutGuests = allGuests.where(checkoutInPeriod).toList();
    final checkoutReceived = checkoutGuests.fold(
      0,
      (sum, g) => sum + g.checkoutAmount,
    );
    return Scaffold(
      appBar: AppBar(title: Text(titles[tab])),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Daily')),
                ButtonSegment(value: 1, label: Text('Weekly')),
                ButtonSegment(value: 2, label: Text('Monthly')),
              ],
              selected: {tab},
              onSelectionChanged: (value) => setState(() => tab = value.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Guests'),
                        Text('${guests.length}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount'),
                        Text('Rs. $total'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Advance Received'),
                        Text('Rs. $advance'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Check-out Guests'),
                        Text('${checkoutGuests.length}'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Check-out par mile'),
                        Text('Rs. $checkoutReceived'),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Balance Pending',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Rs. $balance',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Kharcha'),
                        Text(
                          'Rs. ${allExpenses.where(expenseInPeriod).fold(0, (sum, e) => sum + e.amount)}',
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Munafa (Advance - Kharcha)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          'Rs. ${advance - allExpenses.where(expenseInPeriod).fold(0, (sum, e) => sum + e.amount)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                            fontSize: 17,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: guests.isEmpty
                ? const Center(
                    child: Text(
                      'No entries in this period.',
                      style: TextStyle(fontSize: 17),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    itemCount: guests.length,
                    itemBuilder: (context, index) {
                      final guest = guests[index];
                      return Card(
                        child: ListTile(
                          title: Text(
                            '${guest.name} - Room ${guest.roomNumber}',
                          ),
                          subtitle: Text(
                            '${guest.checkIn.day}/${guest.checkIn.month}/${guest.checkIn.year}\n'
                            'Total Rs. ${guest.totalAmount} | Advance Rs. ${guest.advance} | Balance Rs. ${guest.balance}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class AccessListPage extends StatefulWidget {
  const AccessListPage({super.key});
  @override
  State<AccessListPage> createState() => _AccessListPageState();
}

class _AccessListPageState extends State<AccessListPage> {
  void openForm({UserAccount? user, int? index}) {
    if (user?.role == 'Owner') return;

    final nameController = TextEditingController(text: user?.name ?? '');
    final pinController = TextEditingController(text: user?.pin ?? '');
    String role = user?.role ?? 'Reception';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(user == null ? 'Add User' : 'Edit User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN'),
              ),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'Manager', child: Text('Manager')),
                  DropdownMenuItem(
                    value: 'Reception',
                    child: Text('Reception'),
                  ),
                ],
                onChanged: (value) =>
                    setDialogState(() => role = value ?? 'Reception'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isEmpty || pinController.text.isEmpty)
                  return;
                setState(() {
                  final account = UserAccount(
                    name: nameController.text,
                    role: role,
                    pin: pinController.text,
                    isActive: user?.isActive ?? true,
                  );
                  if (index == null) {
                    allUsers.add(account);
                  } else {
                    allUsers[index] = account;
                  }
                });
                addLog(
                  '${user == null ? 'Added' : 'Edited'} user '
                  '${nameController.text} ($role)',
                );
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void changeOwnerName(UserAccount owner) {
    final nameController = TextEditingController(text: owner.name);
    String error = '';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Apna Naam Badlo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Naya Naam likho',
                  hintText: 'Maslan: Shahab Khan',
                ),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(error, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = nameController.text.trim();
                if (newName.isEmpty) {
                  setDialogState(() => error = 'Naam khaali nahi ho sakta.');
                  return;
                }
                if (allUsers.any((u) => u != owner && u.name == newName)) {
                  setDialogState(
                    () => error = 'Ye naam pehle se kisi aur ka hai.',
                  );
                  return;
                }

                final oldName = owner.name;

                // Recovery Code naye naam par le jao

                // Purana kharcha naye naam par le jao
                for (final expense in allOwnerExpenses) {
                  if (expense.ownerName == oldName) {
                    expense.ownerName = newName;
                  }
                }

                setState(() => owner.name = newName);
                addLog('Owner ne naam badla: $oldName se $newName');
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Naam badal gaya: $newName')),
                );
              },
              child: const Text('Naam Badal Do'),
            ),
          ],
        ),
      ),
    );
  }

  void changeOwnerPin(UserAccount owner) {
    final oldController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    final recoveryController = TextEditingController(
      text: recoveryCodeForOwner(owner),
    );
    String error = '';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Owner PIN Badlo'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: oldController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Purana PIN likho',
                  ),
                ),
                TextField(
                  controller: newController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Naya PIN likho',
                  ),
                ),
                TextField(
                  controller: confirmController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Naya PIN dobara likho',
                  ),
                ),
                TextField(
                  controller: recoveryController,
                  decoration: const InputDecoration(
                    labelText: 'Recovery Code (PIN bhool jao to kaam aayega)',
                    hintText: 'Maslan: Rose786',
                  ),
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(error, style: const TextStyle(color: Colors.red)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (oldController.text != owner.pin) {
                  setDialogState(() => error = 'Purana PIN ghalat hai.');
                  return;
                }
                if (newController.text.length < 4) {
                  setDialogState(
                    () => error = 'Naya PIN kam se kam 4 number ka ho.',
                  );
                  return;
                }
                if (newController.text != confirmController.text) {
                  setDialogState(
                    () => error = 'Naya PIN dono jagah ek jaisa nahi hai.',
                  );
                  return;
                }
                if (allUsers.any(
                  (u) => u != owner && u.pin == newController.text,
                )) {
                  setDialogState(
                    () => error =
                        'Ye PIN pehle se kisi aur ka hai, doosra rakho.',
                  );
                  return;
                }

                setState(() {
                  owner.pin = newController.text;
                  owner.isActive = true;
                });
                if (recoveryController.text.trim().isNotEmpty) {
                  setRecoveryCodeForOwner(
                    owner,
                    recoveryController.text.trim(),
                  );
                }
                addLog('Owner ne apna PIN badla');
                Navigator.pop(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('PIN badal gaya. Naya PIN yaad rakhna.'),
                  ),
                );
              },
              child: const Text('PIN Badal Do'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    for (final user in allUsers) {
      if (user.role == 'Owner') user.isActive = true;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Access List')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: allUsers.length,
        itemBuilder: (context, index) {
          final user = allUsers[index];
          final isOwner = user.role == 'Owner';

          return Card(
            child: ListTile(
              leading: Icon(
                isOwner ? Icons.lock : Icons.person,
                size: 34,
                color: isOwner ? const Color(0xFFC9A227) : null,
              ),
              title: Text(user.name),
              subtitle: Text(
                isOwner
                    ? 'Owner - Permanent ON'
                    : '${user.role} - PIN: ${user.pin}',
              ),
              trailing: isOwner
                  ? (currentUser?.name == user.name
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                tooltip: 'Naam Badlo',
                                onPressed: () => changeOwnerName(user),
                              ),
                              ElevatedButton.icon(
                                onPressed: () => changeOwnerPin(user),
                                icon: const Icon(Icons.key, size: 18),
                                label: const Text('PIN Badlo'),
                              ),
                            ],
                          )
                        : const Chip(
                            avatar: Icon(Icons.lock, size: 18),
                            label: Text('Permanent ON'),
                          ))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: user.isActive,
                          onChanged: (value) {
                            setState(() => user.isActive = value);
                            saveData();
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => openForm(user: user, index: index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () {
                            setState(() => allUsers.removeAt(index));
                            addLog('Deleted user ${user.name}');
                          },
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class ActivityLogPage extends StatefulWidget {
  const ActivityLogPage({super.key});
  @override
  State<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends State<ActivityLogPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity Log')),
      body: allLogs.isEmpty
          ? const Center(child: Text('Koi activity nahi'))
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: allLogs.length,
              itemBuilder: (context, index) {
                final log = allLogs[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.history),
                    title: Text(log.action),
                    subtitle: Text(
                      '${log.userName} (${log.role})\n${'${log.time.day}/${log.time.month}/${log.time.year}'}',
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }
}

List<String> reportLines(DateTime start, DateTime end) {
  final guests = allGuests
      .where((g) => !g.checkIn.isBefore(start) && g.checkIn.isBefore(end))
      .toList();
  final expenses = allExpenses
      .where((e) => !e.date.isBefore(start) && e.date.isBefore(end))
      .toList();
  final ownerExpenses = allOwnerExpenses
      .where((e) => !e.date.isBefore(start) && e.date.isBefore(end))
      .toList();
  final ownerNames = <String>{
    for (final u in allUsers)
      if (u.role == 'Owner') u.name,
    for (final e in ownerExpenses) e.ownerName,
  };
  final ownerExpenseLines = <String>[];
  for (final ownerName in ownerNames) {
    final list = ownerExpenses.where((e) => e.ownerName == ownerName).toList();
    final total = list.fold(0, (sum, e) => sum + e.amount);
    ownerExpenseLines.add('$ownerName: Rs. $total');
    if (list.isEmpty) ownerExpenseLines.add('  Koi kharcha nahi');
    for (final e in list) {
      ownerExpenseLines.add(
        '  ${e.date.day}/${e.date.month}/${e.date.year} - ${e.title} - Rs. ${e.amount}',
      );
    }
    ownerExpenseLines.add('');
  }
  final totalAmount = guests.fold(0, (sum, g) => sum + g.totalAmount);
  final totalAdvance = guests.fold(0, (sum, g) => sum + g.advance);
  final totalBalance = guests.fold(0, (sum, g) => sum + g.balance);
  final totalExpense = expenses.fold(0, (sum, e) => sum + e.amount);

  return [
    'Guests: ${guests.length}',
    'Total Amount: Rs. $totalAmount',
    'Advance Received: Rs. $totalAdvance',
    'Balance Baki: Rs. $totalBalance',
    'Expenses: Rs. $totalExpense',
    'Owner Kharcha Total: Rs. ${ownerExpenses.fold(0, (sum, e) => sum + e.amount)}',
    'Net (Advance - Expenses): Rs. ${totalAdvance - totalExpense}',
    '',
    '--- GUESTS ---',
    if (guests.isEmpty) 'No guests',
    'Date       | Name               | Room | CNIC            | Mobile      | Address / Kahan se     | Kis kaam ke liye   | Total    | Advance  | Balance',
    '-----------+--------------------+------+-----------------+-------------+------------------------+--------------------+----------+----------+----------',
    for (final g in guests)
      '${'${g.checkIn.day}/${g.checkIn.month}/${g.checkIn.year}'.padRight(10)} | '
          '${g.name.padRight(18).substring(0, 18)} | '
          '${g.roomNumber.padRight(4)} | '
          '${g.cnic.padRight(15).substring(0, 15)} | '
          '${g.mobile.padRight(11).substring(0, 11)} | '
          '${g.address.padRight(22).substring(0, 22)} | '
          '${g.purpose.padRight(18).substring(0, 18)} | '
          '${g.totalAmount.toString().padRight(8)} | '
          '${g.advance.toString().padRight(8)} | '
          '${g.balance}',
    '',
    '--- EXPENSES ---',
    if (expenses.isEmpty) 'No expenses',
    for (final e in expenses)
      '${e.date.day}/${e.date.month}/${e.date.year} - ${e.title} - Rs. ${e.amount}',
    '',
    '--- OWNER KHARCHA (har Owner alag) ---',
    ...ownerExpenseLines,
  ];
}

void autoDownloadReports() {
  final now = DateTime.now();
  final storage = html.window.localStorage;

  final yesterday = DateTime(now.year, now.month, now.day - 1);
  final dailyKey = '${yesterday.year}-${yesterday.month}-${yesterday.day}';
  if (storage['lastDailyPdf'] != dailyKey) {
    downloadTextPdf(
      'RoseHotel_Daily_$dailyKey.pdf',
      'ROSE HOTEL - Daily Report $dailyKey',
      reportLines(
        yesterday,
        DateTime(yesterday.year, yesterday.month, yesterday.day + 1),
      ),
    );
    storage['lastDailyPdf2'] = dailyKey;
  }

  final lastMonth = DateTime(now.year, now.month - 1);
  final monthlyKey = '${lastMonth.year}-${lastMonth.month}';
  if (storage['lastMonthlyPdf3'] != monthlyKey) {
    downloadTextPdf(
      'RoseHotel_Monthly_$monthlyKey.pdf',
      'ROSE HOTEL - Monthly Report $monthlyKey',
      reportLines(lastMonth, DateTime(now.year, now.month)),
    );
    storage['lastMonthlyPdf4'] = monthlyKey;
  }
}

class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});
  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  final titleController = TextEditingController();
  final amountController = TextEditingController();

  void addExpense() {
    final amount = int.tryParse(amountController.text) ?? 0;
    if (titleController.text.isEmpty || amount == 0) return;
    setState(() {
      allExpenses.add(
        Expense(
          title: titleController.text,
          amount: amount,
          date: DateTime.now(),
        ),
      );
    });
    saveData();
    addLog('Expense added: ${titleController.text} Rs. $amount');
    titleController.clear();
    amountController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayTotal = allExpenses
        .where(
          (e) =>
              e.date.year == now.year &&
              e.date.month == now.month &&
              e.date.day == now.day,
        )
        .fold(0, (sum, e) => sum + e.amount);
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Card(
              color: Colors.red.shade50,
              child: ListTile(
                title: const Text('Aaj ka kharcha'),
                trailing: Text(
                  'Rs. $todayTotal',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                    fontSize: 17,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Kharcha kis cheez ka? (Sabzi, Gas...)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: addExpense,
                icon: const Icon(Icons.add),
                label: const Text('Kharcha Add Karo'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: allExpenses.isEmpty
                  ? const Center(child: Text('Koi kharcha nahi'))
                  : ListView.builder(
                      itemCount: allExpenses.length,
                      itemBuilder: (context, index) {
                        final expense =
                            allExpenses[allExpenses.length - 1 - index];
                        return Card(
                          child: ListTile(
                            leading: const Icon(
                              Icons.receipt_long,
                              color: Colors.red,
                            ),
                            title: Text(expense.title),
                            subtitle: Text(
                              '${expense.date.day}/${expense.date.month}/${expense.date.year}',
                            ),
                            trailing: Text(
                              'Rs. ${expense.amount}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class OwnerExpensesPage extends StatefulWidget {
  const OwnerExpensesPage({super.key});
  @override
  State<OwnerExpensesPage> createState() => _OwnerExpensesPageState();
}

class _OwnerExpensesPageState extends State<OwnerExpensesPage> {
  String? selectedOwner;

  List<String> get owners => allUsers
      .where((user) => user.role == 'Owner')
      .map((user) => user.name)
      .toList();

  bool isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  int todayTotal(String ownerName) => allOwnerExpenses
      .where((e) => e.ownerName == ownerName && isToday(e.date))
      .fold(0, (sum, e) => sum + e.amount);

  void openForm() {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    String ownerName = selectedOwner ?? owners.first;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Owner Kharcha Add Karo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: ownerName,
                decoration: const InputDecoration(
                  labelText: 'Kis Owner ka kharcha hai?',
                ),
                items: owners
                    .map(
                      (name) =>
                          DropdownMenuItem(value: name, child: Text(name)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setDialogState(() => ownerName = value ?? 'Owner'),
              ),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Kharcha kis cheez par hua',
                  hintText: 'Petrol, Khana, Ghar ka saman',
                ),
              ),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (Rs.)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = int.tryParse(amountController.text) ?? 0;
                if (titleController.text.isEmpty || amount == 0) return;
                setState(() {
                  allOwnerExpenses.add(
                    OwnerExpense(
                      ownerName: ownerName,
                      title: titleController.text,
                      amount: amount,
                      date: DateTime.now(),
                      addedBy: currentUser?.name ?? '',
                    ),
                  );
                  selectedOwner = ownerName;
                });
                addLog(
                  'Owner kharcha: $ownerName - ${titleController.text} Rs. $amount',
                );
                Navigator.pop(context);
              },
              child: const Text('Save Karo'),
            ),
          ],
        ),
      ),
    );
  }

  void renameSelectedOwner() {
    final owner = allUsers.firstWhere(
      (user) => user.role == 'Owner' && user.name == selectedOwner,
    );
    final nameController = TextEditingController(text: owner.name);
    String error = '';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Owner Ka Naam Badlo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Naya Naam likho',
                  hintText: 'Maslan: Shahab Khan',
                ),
              ),
              if (error.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(error, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final newName = nameController.text.trim();
                if (newName.isEmpty) {
                  setDialogState(() => error = 'Naam khaali nahi ho sakta.');
                  return;
                }
                if (allUsers.any((u) => u != owner && u.name == newName)) {
                  setDialogState(
                    () => error = 'Ye naam pehle se kisi aur ka hai.',
                  );
                  return;
                }
                final oldName = owner.name;
                for (final expense in allOwnerExpenses) {
                  if (expense.ownerName == oldName) {
                    expense.ownerName = newName;
                  }
                }
                setState(() {
                  owner.name = newName;
                  selectedOwner = newName;
                });
                addLog('Owner ne naam badla: $oldName se $newName');
                Navigator.pop(context);
              },
              child: const Text('Naam Badal Do'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    selectedOwner ??= owners.first;
    final todayList = allOwnerExpenses
        .where((e) => e.ownerName == selectedOwner && isToday(e.date))
        .toList()
        .reversed
        .toList();
    final oldList = allOwnerExpenses
        .where((e) => e.ownerName == selectedOwner && !isToday(e.date))
        .toList()
        .reversed
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Owner Kharcha')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: openForm,
        icon: const Icon(Icons.add),
        label: const Text('Kharcha Add Karo'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Row(
            children: [
              for (final name in owners)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ElevatedButton(
                      onPressed: () => setState(() => selectedOwner = name),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedOwner == name
                            ? const Color(0xFFC9A227)
                            : const Color(0xFF0B3D2E),
                      ),
                      child: Text(name),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final name in owners)
                Expanded(
                  child: Card(
                    color: selectedOwner == name
                        ? const Color(0xFF0B3D2E)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              color: selectedOwner == name
                                  ? Colors.white70
                                  : null,
                            ),
                          ),
                          Text(
                            'Rs. ${todayTotal(name)}',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: selectedOwner == name
                                  ? Colors.white
                                  : null,
                            ),
                          ),
                          Text(
                            'Aaj ka kharcha',
                            style: TextStyle(
                              fontSize: 12,
                              color: selectedOwner == name
                                  ? Colors.white70
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$selectedOwner - Aaj ka kharcha',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Naam Badlo',
                onPressed: renameSelectedOwner,
              ),
            ],
          ),
          if (todayList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Aaj abhi koi kharcha add nahi hua.'),
            ),
          for (final expense in todayList) _expenseTile(expense),
          const SizedBox(height: 16),
          Text(
            '$selectedOwner - Purana kharcha',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          if (oldList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Purana koi kharcha nahi hai.'),
            ),
          for (final expense in oldList) _expenseTile(expense),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _expenseTile(OwnerExpense expense) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.account_balance_wallet, size: 32),
        title: Text(expense.title),
        subtitle: Text(
          '${expense.date.day}/${expense.date.month}/${expense.date.year} '
          '${expense.date.hour.toString().padLeft(2, '0')}:'
          '${expense.date.minute.toString().padLeft(2, '0')}\n'
          'Add kiya: ${expense.addedBy}',
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rs. ${expense.amount}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () {
                setState(() => allOwnerExpenses.remove(expense));
                addLog(
                  'Owner kharcha delete: ${expense.ownerName} - '
                  '${expense.title} Rs. ${expense.amount}',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
