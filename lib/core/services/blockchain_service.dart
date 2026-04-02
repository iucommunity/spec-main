import 'package:cloud_functions/cloud_functions.dart';

class BlockchainService {
  static generatePermitParams(
      String contractAddress,
      String eventId,
      int ticketId,
      int quantity,
      String walletAddress) async {
    return FirebaseFunctions.instance
        .httpsCallable('generatePermitParams')
        .call({
      'contractAddress': contractAddress,
      'eventId': eventId,
      'ticketId': ticketId,
      'quantity': quantity,
      'walletAddress': walletAddress
    });
  }

  static generateTransactionParams(
      String contractAddress,
      String walletAddress,
      String functionName,
      Map<String, dynamic> params) async {
    return FirebaseFunctions.instance
        .httpsCallable('generateTransactionParams')
        .call({
      'contractAddress': contractAddress,
      'walletAddress': walletAddress,
      'functionName': functionName,
      'params': params
    });
  }

  static relayTransaction(String functionSignature, String contractAddress,
      String walletAddress, Map<String, dynamic> splitted) async {
    return FirebaseFunctions.instance.httpsCallable('relayTransaction').call({
      'functionSignature': functionSignature,
      'contractAddress': contractAddress,
      'walletAddress': walletAddress,
      'sigR': splitted['r'],
      'sigS': splitted['s'],
      'sigV': splitted['v']
    });
  }
}
