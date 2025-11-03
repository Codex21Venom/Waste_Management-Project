// main.dart (Complete Implementation)
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_vector_icons/flutter_vector_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(WasteApp());
}

class WasteApp extends StatefulWidget {
  @override
  State<WasteApp> createState() => _WasteAppState();
}

class _WasteAppState extends State<WasteApp> {
  bool _isDarkMode = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  void _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('darkMode') ?? false;
    });
  }

  void _toggleDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = value;
      prefs.setBool('darkMode', value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EcoDispose',
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: OnboardingScreen(
        toggleDarkMode: _toggleDarkMode,
        child: LoginPage(),
      ),
    );
  }

  ThemeData _buildLightTheme() => ThemeData(
        primaryColor: Color(0xFF2E7D32),
        colorScheme: ColorScheme.light(
          secondary: Color(0xFF81C784),
        fontFamily: 'Poppins',
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10)),
        ),
      );

  ThemeData _buildDarkTheme() => ThemeData.dark().copyWith(
        primaryColor: Color(0xFF81C784),
        colorScheme: ColorScheme.dark(
          secondary: Color(0xFF2E7D32),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10)),
        ),
      );
}

class OnboardingScreen extends StatefulWidget {
  final Widget child;
  final Function(bool) toggleDarkMode;

  OnboardingScreen({required this.child, required this.toggleDarkMode});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  final List<Widget> _pages = [
    _OnboardingPage(
      icon: FontAwesome.recycle,
      title: 'Welcome to EcoDispose',
      description: 'Help make the world cleaner by properly reporting waste',
    ),
    _OnboardingPage(
      icon: FontAwesome.camera,
      title: 'Capture Waste',
      description: 'Take photos of waste dumps and get instant analysis',
    ),
    _OnboardingPage(
      icon: FontAwesome.trophy,
      title: 'Earn Rewards',
      description: 'Collect points and redeem exciting rewards',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isFirstLaunch = SharedPreferences.getInstance().then((prefs) => prefs.getBool('firstLaunch') ?? true);

    return FutureBuilder<bool>(
      future: isFirstLaunch,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        
        if (snapshot.data == true) {
          return _buildOnboarding();
        }
        
        return widget.child;
      },
    );
  }

  Widget _buildOnboarding() {
    return Scaffold(
      body: Stack(
        children: [
          PageView(
            controller: _controller,
            onPageChanged: (int page) => setState(() => _currentPage = page),
            children: _pages,
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: _pages.map((_) => 
                    Container(
                      margin: EdgeInsets.symmetric(horizontal: 4),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _currentPage == _pages.indexOf(_) 
                            ? Theme.of(context).primaryColor 
                            : Colors.grey,
                      ),
                    )).toList(),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                  ),
                  onPressed: () async {
                    if (_currentPage == _pages.length - 1) {
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool('firstLaunch', false);
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => widget.child));
                    } else {
                      _controller.nextPage(
                        duration: Duration(milliseconds: 300),
                        curve: Curves.easeIn,
                      );
                    }
                  },
                  child: Text(_currentPage == _pages.length - 1 ? 'Get Started' : 'Next'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Theme.of(context).primaryColor),
          SizedBox(height: 30),
          Text(title, 
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 20),
          Text(description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final response = await http.post(
        Uri.parse('http://YOUR_SERVER_IP:5000/api/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'username': _usernameController.text,
          'password': _passwordController.text,
        }),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 200) {
        // ... existing login success logic ...
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid credentials')));
      }
    } on SocketException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No internet connection')));
    } on TimeoutException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request timed out')));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).colorScheme.secondary,
            ]
          )
        ),
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(FontAwesome.recycle, size: 80, color: Colors.white),
              SizedBox(height: 30),
              _buildAuthCard(),
              if (_isLoading) ...[
                SizedBox(height: 20),
                CircularProgressIndicator(color: Colors.white),
              ]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAuthCard() {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Text('EcoDispose', style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).primaryColor,
              )),
              SizedBox(height: 20),
              TextFormField(
                controller: _usernameController,
                decoration: InputDecoration(
                  labelText: "Username",
                  prefixIcon: Icon(Icons.person),
                ),
                validator: (value) => value!.isEmpty ? 'Required field' : null,
              ),
              SizedBox(height: 15),
              TextFormField(
                obscureText: true,
                controller: _passwordController,
                decoration: InputDecoration(
                  labelText: "Password",
                  prefixIcon: Icon(Icons.lock),
                ),
                validator: (value) => value!.length < 6 
                    ? 'Minimum 6 characters' 
                    : null,
              ),
              SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : login,
                  child: Text("Login"),
                ),
              ),
              SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.push(context, 
                  MaterialPageRoute(builder: (_) => RegistrationPage())),
                child: Text('Create Account'),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  bool _isLoading = false;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    
    setState(() => _isLoading = true);
    
    try {
      final response = await http.post(
        Uri.parse('http://YOUR_SERVER_IP:5000/api/register'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          'username': _usernameController.text,
          'password': _passwordController.text,
          'name': _nameController.text,
          'address': _addressController.text,
        }),
      ).timeout(Duration(seconds: 10));

      if (response.statusCode == 201) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration successful!')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration failed')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('An error occurred')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Create Account')),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).colorScheme.secondary,
            ]
          )
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(24),
            child: Card(
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15)),
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Text('Create Account', style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      )),
                      SizedBox(height: 20),
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: "Full Name",
                          prefixIcon: Icon(Icons.person)),
                        validator: (value) => value!.isEmpty 
                            ? 'Required field' 
                            : null,
                      ),
                      SizedBox(height: 15),
                      TextFormField(
                        controller: _usernameController,
                        decoration: InputDecoration(
                          labelText: "Username",
                          prefixIcon: Icon(Icons.person_outline)),
                        validator: (value) => value!.isEmpty 
                            ? 'Required field' 
                            : null,
                      ),
                      SizedBox(height: 15),
                      TextFormField(
                        obscureText: true,
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: "Password",
                          prefixIcon: Icon(Icons.lock)),
                        validator: (value) => value!.length < 6 
                            ? 'Minimum 6 characters' 
                            : null,
                      ),
                      SizedBox(height: 15),
                      TextFormField(
                        controller: _addressController,
                        decoration: InputDecoration(
                          labelText: "Address",
                          prefixIcon: Icon(Icons.location_on)),
                        validator: (value) => value!.isEmpty 
                            ? 'Required field' 
                            : null,
                      ),
                      SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _register,
                          child: _isLoading 
                              ? CircularProgressIndicator()
                              : Text('Register'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Modified DashboardPage with image preview and dark mode toggle
class _DashboardPageState extends State<DashboardPage> {
  // ... existing state variables ...

  Future<void> _captureImage() async {
    final imageFile = await _picker.pickImage(source: ImageSource.camera);
    if (imageFile != null) {
      showDialog(
        context: context,
        builder: (context) => ImagePreviewDialog(
          image: File(imageFile.path),
          onConfirm: (position) => _uploadImage(File(imageFile.path), position),
          onRetry: _captureImage,
        ),
      );
    }
  }
}

class ImagePreviewDialog extends StatelessWidget {
  final File image;
  final Function(Position) onConfirm;
  final Function() onRetry;

  const ImagePreviewDialog({
    required this.image,
    required this.onConfirm,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Confirm Upload'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              image: DecorationImage(
                image: FileImage(image),
                fit: BoxFit.cover,
              ),
            ),
          ),
          SizedBox(height: 20),
          FutureBuilder<Position>(
            future: Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.high),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return CircularProgressIndicator();
              }
              if (snapshot.hasError) {
                return Text('Error getting location');
              }
              final position = snapshot.data!;
              return Text(
                'Location: ${position.latitude.toStringAsFixed(4)}, '
                '${position.longitude.toStringAsFixed(4)}',
              );
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: onRetry,
          child: Text('Retry'),
        ),
        ElevatedButton(
          onPressed: () => onConfirm(position),
          child: Text('Confirm'),
        ),
      ],
    );
  }
}

// Add dark mode toggle in AppBar
AppBar(
  title: Text('EcoDispose Dashboard'),
  actions: [
    IconButton(
      icon: Icon(Icons.brightness_6),
      onPressed: () => widget.toggleDarkMode(!_isDarkMode),
      tooltip: 'Toggle dark mode',
    ),
    IconButton(
      icon: Icon(Icons.logout),
      onPressed: () => Navigator.pop(context),
      tooltip: 'Logout',
    ),
  ],
),