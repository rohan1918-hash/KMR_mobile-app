import '../../../core/network/api_client.dart';
import '../../../core/constants/api_constants.dart';

class SupportMessage {
  final int id;
  final String sender; // USER | ADMIN | SYSTEM
  final String message;
  final String? createdAt;
  SupportMessage({required this.id, required this.sender, required this.message, this.createdAt});
  factory SupportMessage.fromJson(Map<String, dynamic> j) => SupportMessage(
        id: (j['id'] as num).toInt(),
        sender: j['sender'] ?? 'USER',
        message: j['message'] ?? '',
        createdAt: j['createdAt'],
      );
}

class SupportThread {
  final int ticketId;
  final int? orderId;
  final String type;
  final String subject;
  final String status;
  final List<SupportMessage> messages;
  SupportThread({
    required this.ticketId,
    this.orderId,
    required this.type,
    required this.subject,
    required this.status,
    required this.messages,
  });
  factory SupportThread.fromJson(Map<String, dynamic> j) => SupportThread(
        ticketId: (j['ticketId'] as num).toInt(),
        orderId: (j['orderId'] as num?)?.toInt(),
        type: j['type'] ?? 'ISSUE',
        subject: j['subject'] ?? '',
        status: j['status'] ?? 'OPEN',
        messages: (j['messages'] as List? ?? [])
            .map((e) => SupportMessage.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// API client for support tickets + live chat threads.
class SupportService {
  const SupportService._();

  /// Raise a support ticket, returns the new ticket id.
  static Future<int> createTicket({
    int? orderId,
    required String type, // ISSUE | RETURN | EXCHANGE
    required String subject,
    String? message,
  }) async {
    final res = await ApiClient.dio.post(ApiConstants.support, data: {
      if (orderId != null) 'orderId': orderId,
      'type': type,
      'subject': subject,
      if (message != null) 'message': message,
    });
    return (res.data['id'] as num).toInt();
  }

  /// Full chat thread (ticket + messages).
  static Future<SupportThread> thread(int ticketId) async {
    final res = await ApiClient.dio.get('${ApiConstants.support}/$ticketId/thread');
    return SupportThread.fromJson(res.data as Map<String, dynamic>);
  }

  /// Post a customer message into the thread.
  static Future<SupportThread> reply(int ticketId, String message) async {
    final res = await ApiClient.dio
        .post('${ApiConstants.support}/$ticketId/reply', data: {'message': message});
    return SupportThread.fromJson(res.data as Map<String, dynamic>);
  }

  /// The current user's tickets (to resume an existing chat).
  static Future<List<Map<String, dynamic>>> myTickets() async {
    final res = await ApiClient.dio.get(ApiConstants.support);
    return (res.data as List).cast<Map<String, dynamic>>();
  }
}
