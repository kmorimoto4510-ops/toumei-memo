import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

void main() {
  runApp(TransparentMemoApp());
}

class TransparentMemoApp extends StatefulWidget {
  @override
  _TransparentMemoAppState createState() => _TransparentMemoAppState();
}

class _TransparentMemoAppState extends State<TransparentMemoApp> {
  List<Map<String, dynamic>> memos = [];
  stt.SpeechToText _speech;
  bool _isListening = false;
  String _currentText = "";

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _loadMemos();
  }

  Future<Database> _openDB() async {
    return openDatabase(
      join(await getDatabasesPath(), 'memo.db'),
      onCreate: (db, version) {
        return db.execute(
            'CREATE TABLE memos(id INTEGER PRIMARY KEY, text TEXT, timestamp TEXT)');
      },
      version: 1,
    );
  }

  Future<void> _loadMemos() async {
    final db = await _openDB();
    final List<Map<String, dynamic>> maps = await db.query('memos', orderBy: "timestamp DESC");
    setState(() {
      memos = maps;
    });
  }

  Future<void> _addMemo(String text) async {
    final db = await _openDB();
    await db.insert('memos', {'text': text, 'timestamp': DateTime.now().toString()});
    _loadMemos();
  }

  void _startListening() async {
    bool available = await _speech.initialize();
    if (available) {
      setState(() => _isListening = true);
      _speech.listen(onResult: (val) {
        setState(() {
          _currentText = val.recognizedWords;
        });
      });
    }
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
      if (_currentText.isNotEmpty) {
        _addMemo(_currentText);
        _currentText = "";
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                padding: EdgeInsets.all(16),
                margin: EdgeInsets.only(top: 50),
                color: Colors.white.withOpacity(0.5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '今日のメモ',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    for (var memo in memos)
                      ListTile(
                        title: Text(memo['text']),
                        subtitle: Text(memo['timestamp']),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
                          onPressed: _isListening ? _stopListening : _startListening,
                        ),
                        IconButton(
                          icon: Icon(Icons.add),
                          onPressed: () {
                            _addMemo("手動メモ追加: ${DateTime.now()}");
                          },
                        )
                      ],
                    )
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
