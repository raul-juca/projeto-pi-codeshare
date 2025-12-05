import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatPage extends StatefulWidget {
  final String chatId;
  final String targetUserId;
  final String targetUserName;
  final String targetUserPhotoUrl;

  const ChatPage({
    Key? key,
    required this.chatId,
    required this.targetUserId,
    required this.targetUserName,
    required this.targetUserPhotoUrl,
  }) : super(key: key);

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final String currentUserId = _auth.currentUser!.uid;
    _messageController.clear();

    final messageData = {
      'text': text,
      'senderId': currentUserId,
      'timestamp': FieldValue.serverTimestamp(),
    };

    final chatData = {
      'lastMessage': text,
      'lastMessageTimestamp': FieldValue.serverTimestamp(),
      'participants': [currentUserId, widget.targetUserId],
      'lastMessageSenderId': currentUserId,
    };

    final chatDocRef = _firestore.collection('chats').doc(widget.chatId);

    final targetUserRef = _firestore
        .collection('usuarios')
        .doc(widget.targetUserId);
    targetUserRef.update({'unreadMessageCount': FieldValue.increment(1)});

    await chatDocRef.collection('messages').add(messageData);
    await chatDocRef.set(chatData, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF5E60CE),
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: widget.targetUserPhotoUrl.isNotEmpty
                  ? NetworkImage(widget.targetUserPhotoUrl)
                  : null,
              child: widget.targetUserPhotoUrl.isEmpty
                  ? const Icon(Icons.person, size: 16)
                  : null,
            ),
            const SizedBox(width: 10),
            Text(widget.targetUserName, style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data?.docs ?? [];

                if (messages.isEmpty) {
                  return const Center(child: Text('Nenhuma mensagem ainda.'));
                }

                return ListView.builder(
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == currentUser;

                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisAlignment: isMe
                            ? MainAxisAlignment.end
                            : MainAxisAlignment.start,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (!isMe) ...[
                            CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.grey[300],
                              backgroundImage:
                                  widget.targetUserPhotoUrl.isNotEmpty
                                  ? NetworkImage(widget.targetUserPhotoUrl)
                                  : null,
                              child: widget.targetUserPhotoUrl.isEmpty
                                  ? const Icon(
                                      Icons.person,
                                      size: 14,
                                      color: Colors.grey,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                          ],

                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? const Color(0xFF5E60CE)
                                    : Colors.grey.shade800,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: isMe
                                      ? const Radius.circular(16)
                                      : const Radius.circular(2),
                                  bottomRight: isMe
                                      ? const Radius.circular(2)
                                      : const Radius.circular(16),
                                ),
                              ),
                              child: Text(
                                data['text'] ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),

                          if (isMe) const SizedBox(width: 30),
                          if (!isMe) const SizedBox(width: 30),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: Theme.of(context).cardColor,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Digite uma mensagem...',
                      hintStyle: TextStyle(color: Colors.grey.shade500),
                      border: InputBorder.none,
                      filled: true,
                      fillColor: Colors.black12,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF5E60CE)),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
