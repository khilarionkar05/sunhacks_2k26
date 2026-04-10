import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:socket_io_client/socket_io_client.dart' as io;

void main() => runApp(const DecisionEngineApp());

class DecisionEngineApp extends StatelessWidget {
  const DecisionEngineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F7FB),
        primaryColor: const Color(0xFF6C63FF),
        fontFamily: 'Poppins',
      ),
      home: const Dashboard(),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with TickerProviderStateMixin {
  final TextEditingController _queryController = TextEditingController();
  final List<Map<String, dynamic>> _history = [];
  bool _isLoading = false;

  late stt.SpeechToText _speech;
  bool _isListening = false;

  // Animation Controllers for Voice "Wave"
  late AnimationController _waveController;
  late Animation<double> _waveAnimation;

  // Change this to your laptop's current IPv4
  final String apiUrl = "http://20.20.18.53:8000/ask";
  late io.Socket socket;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _waveAnimation = Tween<double>(begin: 0.9, end: 1.3).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.easeInOutQuart),
    );

    initSocket();
  }

  void initSocket() {
    socket = io.io('http://20.20.18.53:8000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    socket.onConnect((_) => debugPrint('✅ Secure Link Established'));

    socket.on('new_ingestion', (data) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF6C63FF),
          behavior: SnackBarBehavior.floating,
          content: Text("🚀 Memory Updated: ${data['title']}"),
        ),
      );
    });
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(onResult: (val) => setState(() => _queryController.text = val.recognizedWords));
      }
    } else {
      setState(() => _isListening = false);
      await _speech.stop();
      if (_queryController.text.isNotEmpty) handleAnalyze();
    }
  }

  Future<void> handleAnalyze() async {
    if (_queryController.text.isEmpty) return;
    String userQuery = _queryController.text;

    setState(() {
      _isLoading = true;
      _queryController.clear();
    });

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"prompt": userQuery}),
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _history.add({"isUser": true, "text": userQuery});
          _history.add({
            "isUser": false,
            "text": data['answer'] ?? "No match found.",
            "logic": data['logic'] ?? "Strategic reasoning validated.",
            "ref": data['source'] ?? "Internal Archive",
          });
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("⚠️ Server Offline")));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE0E7FF), Color(0xFFFDF2F8), Color(0xFFE0F7FA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _history.length,
                      itemBuilder: (context, index) => _buildChatBubble(_history[index]),
                    ),
                  ),
                  if (_isLoading) _buildLoadingIndicator(),
                  _buildFloatingInput(),
                ],
              ),
            ),
            if (_isListening) _buildVoiceOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFF6C63FF)),
          const SizedBox(width: 10),
          ShaderMask(
            shaderCallback: (bounds) => const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF00C9FF)],
            ).createShader(bounds),
            child: const Text(
              "AXON ENGINE",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg) {
    bool isUser = msg['isUser'];
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF6C63FF) : Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isUser ? 20 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 20),
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(msg['text'], style: TextStyle(color: isUser ? Colors.white : Colors.black87, fontSize: 16)),
            if (!isUser) ...[
              const Divider(color: Colors.black12, height: 20),
              Text(msg['logic'], style: const TextStyle(color: Color(0xFF6C63FF), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(8)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.link, size: 12, color: Colors.blueGrey),
                    const SizedBox(width: 4),
                    Flexible(child: Text(msg['ref'], style: const TextStyle(fontSize: 10, color: Colors.blueGrey))),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingInput() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 10, 20, 30),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(35),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 20)],
      ),
      child: Row(
        children: [
          const SizedBox(width: 15),
          Expanded(
            child: TextField(
              controller: _queryController,
              decoration: const InputDecoration(hintText: "Query Decision Memory...", border: InputBorder.none),
            ),
          ),
          GestureDetector(
            onTap: _listen,
            child: CircleAvatar(
              backgroundColor: const Color(0xFF6C63FF),
              child: Icon(_isListening ? Icons.stop : Icons.mic, color: Colors.white),
            ),
          ),
          const SizedBox(width: 5),
          IconButton(onPressed: handleAnalyze, icon: const Icon(Icons.send_rounded, color: Color(0xFF6C63FF))),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return const Padding(
      padding: EdgeInsets.all(8.0),
      child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF6C63FF))),
    );
  }
Widget _buildVoiceOverlay() {
    return BackdropFilter(
      // 🧊 Glassmorphism Blur Effect
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(
        color: Colors.white.withValues(alpha: 0.85),
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 🏷️ Status Label
            const Text(
              "AXON IS LISTENING",
              style: TextStyle(
                color: Color(0xFF6C63FF),
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 50),

            // 🎤 Pulsing Mic Core
            AnimatedBuilder(
              animation: _waveAnimation,
              builder: (context, child) {
                return Container(
                  height: 160 * _waveAnimation.value,
                  width: 160 * _waveAnimation.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6C63FF), Color(0xFF00C9FF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                        blurRadius: 60 * _waveAnimation.value,
                        spreadRadius: 20 * _waveAnimation.value,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.mic, color: Colors.white, size: 60),
                );
              },
            ),

            const SizedBox(height: 70),

            // 🌊 Dynamic Neural Waves (5 Bars)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return AnimatedBuilder(
                  animation: _waveController,
                  builder: (context, child) {
                    // Each bar has a slightly different offset for a "natural" look
                    double height = (25 + (index * 12)) * _waveAnimation.value;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      width: 8,
                      height: height,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFFB983FF)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                        borderRadius: BorderRadius.circular(15),
                      ),
                    );
                  },
                );
              }),
            ),

            const SizedBox(height: 50),

            // 📝 Real-time Transcription Text
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                _queryController.text.isEmpty
                    ? "Start speaking your query..."
                    : _queryController.text,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            
            const SizedBox(height: 40),
            
            // 🛑 Cancel/Stop Hint
            TextButton(
              onPressed: _listen,
              child: const Text(
                "TAP TO ANALYZE",
                style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),  
      ),
    );
  } }