import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:ui';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:socket_io_client/socket_io_client.dart' as io; // 🔥 Added for Socket

void main() => runApp(const DecisionEngineApp());

class DecisionEngineApp extends StatelessWidget {
  const DecisionEngineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        primaryColor: const Color(0xFFFF2D55),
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

class _DashboardState extends State<Dashboard> {
  final TextEditingController _queryController = TextEditingController();
  final List<Map<String, dynamic>> _history = [];
  bool _isLoading = false;
  
  // Voice Logic
  late stt.SpeechToText _speech;
  bool _isListening = false;

  // 🔥 UPDATED IP ADDRESS
  final String apiUrl = "http://20.20.18.53:8000/ask";
  late IO.Socket socket;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    initSocket(); // 🔥 Start Socket Connection
  }

  // 🔥 Initialize Socket.io
  void initSocket() {
    socket = IO.io('http://20.20.18.53:8000', <String, dynamic>{
      'transports': ['websocket'],
      'autoConnect': true,
    });

    socket.onConnect((_) => debugPrint('✅ Connected to AXON Socket'));

    socket.on('new_ingestion', (data) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.pinkAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Text("🚀 New ${data['type']} Synced: ${data['title']}"),
        ),
      );
    });
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'listening') setState(() => _isListening = true);
          if (status == 'notListening' || status == 'done') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) => debugPrint("Speech Error: $error"),
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) => setState(() {
            _queryController.text = val.recognizedWords;
          }),
          listenFor: const Duration(seconds: 30), 
          pauseFor: const Duration(seconds: 3),
        );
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
      ).timeout(const Duration(seconds: 8)); // Added timeout for safety

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _history.add({
            "isUser": true,
            "text": userQuery,
          });

          // ✅ UPDATED TO MATCH NEW PYTHON BACKEND KEYS
          _history.add({
            "isUser": false,
            "text": data['answer'] ?? "No match found.",
            "logic": data['logic'] ?? "Neural Extraction",
            "ref": data['source'] ?? "General Knowledge",
            "ref_data": data,
          });
        });
      }
    } catch (e) {
      debugPrint("Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ Connection Failed: Check Laptop IP & Firewall")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const Icon(Icons.arrow_back_ios_new, size: 18),
        title: Column(
          children: [
            const Text("AXON", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 2)),
            Text("Organizational Memory Agent", style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.5))),
          ],
        ),
        centerTitle: true,
        actions: const [Icon(Icons.more_vert), SizedBox(width: 15)],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: _history.length,
                  itemBuilder: (context, index) => _buildChatBubble(_history[index]),
                ),
              ),
              if (_isLoading) const LinearProgressIndicator(color: Colors.pinkAccent, backgroundColor: Colors.transparent),
              _buildFloatingInput(),
            ],
          ),
          if (_isListening) _buildVoiceOverlay(),
        ],
      ),
    );
  }

  Widget _buildVoiceOverlay() {
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
      child: Container(
        color: Colors.black.withValues(alpha: 0.8),
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("LISTENING TO CONTEXT...", style: TextStyle(color: Colors.pinkAccent, letterSpacing: 2, fontWeight: FontWeight.bold)),
            const SizedBox(height: 50),
            Container(
              height: 120, width: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const RadialGradient(colors: [Color(0xFFE91E63), Color(0xFF9C27B0)]),
                boxShadow: [BoxShadow(color: Colors.pinkAccent.withValues(alpha: 0.3), blurRadius: 40, spreadRadius: 10)]
              ),
              child: const Icon(Icons.mic, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 50),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(_queryController.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(Map<String, dynamic> msg) {
    bool isUser = msg['isUser'];
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.all(16),
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
            decoration: BoxDecoration(
              gradient: isUser 
                ? const LinearGradient(colors: [Color(0xFFE91E63), Color(0xFF9C27B0)]) 
                : null,
              color: isUser ? null : const Color(0xFF1E1E1E), 
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(20),
                topRight: const Radius.circular(20),
                bottomLeft: Radius.circular(isUser ? 20 : 4),
                bottomRight: Radius.circular(isUser ? 4 : 20),
              ),
            ),
            child: Text(msg['text'], style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.4)),
          ),
          if (!isUser) ...[
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology_outlined, color: Colors.pinkAccent, size: 14),
                      const SizedBox(width: 6),
                      // 🔥 Wrap with Flexible to prevent overflow
                      Flexible(
                        child: Text(msg['logic'] ?? "Neural Extraction", 
                          style: const TextStyle(color: Colors.pinkAccent, fontSize: 14),
                          overflow: TextOverflow.visible,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      if (msg['ref_data'] != null) {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => SourceDetail(ref: msg['ref_data'])));
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            msg['ref'].toString().toLowerCase().contains('.pdf') ? Icons.picture_as_pdf : Icons.email,
                            color: Colors.cyanAccent, size: 12
                          ),
                          const SizedBox(width: 6),
                          // 🔥 Wrap with Flexible to prevent overflow
                          Flexible(
                            child: Text(msg['ref'], 
                              style: const TextStyle(color: Colors.cyanAccent, fontSize: 13, fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildFloatingInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 30),
      decoration: const BoxDecoration(color: Colors.black),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              height: 55,
              decoration: BoxDecoration(
                color: const Color(0xFF121212),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
              ),
              child: TextField(
                controller: _queryController,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                decoration: const InputDecoration(
                  hintText: "Query AXON Engine...",
                  hintStyle: TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _listen,
            child: CircleAvatar(
              backgroundColor: _isListening ? Colors.pinkAccent : const Color(0xFF121212),
              child: Icon(_isListening ? Icons.stop : Icons.mic_none, color: Colors.white),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: handleAnalyze,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xFFE91E63), Color(0xFF9C27B0)]),
              ),
              child: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class SourceDetail extends StatelessWidget {
  final dynamic ref;
  const SourceDetail({super.key, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(ref['source'] ?? "Detail"), backgroundColor: Colors.transparent),
      body: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: const Color(0xFF1E1E1E), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white10)),
        child: SingleChildScrollView(
          child: SelectableText(
            ref['answer'] ?? "No content data available.",
            style: TextStyle(fontSize: 18, height: 1.6, color: Colors.white.withValues(alpha: 0.8)),
          ),
        ),
      ),
    );
  }
}