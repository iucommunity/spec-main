import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:spectraven/common/helpers/reown_helper.dart';
import 'package:spectraven/design/tokens.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart';
import 'package:reown_appkit/reown_appkit.dart';

class USDCBalanceWidget extends StatefulWidget {
  const USDCBalanceWidget({super.key});

  @override
  _USDCBalanceWidgetState createState() => _USDCBalanceWidgetState();
}

class _USDCBalanceWidgetState extends State<USDCBalanceWidget> {
  late Web3Client _web3client;
  double _usdcBalance = 0.0;
  late Timer _timer;

  final String usdcContractAddress =
      "0x41E94Eb019C0762f9Bfcf9Fb1E58725BfB0e7582";

  @override
  void initState() {
    super.initState();
    _web3client = Web3Client(
        dotenv.env['RPC_URL'] ?? '',
        Client());
    _fetchBalance();
    _timer = Timer.periodic(Duration(seconds: 5),
        (timer) => _fetchBalance()); // Refresh balance every 15 sec
  }

  @override
  void dispose() {
    _timer.cancel();
    _web3client.dispose();
    super.dispose();
  }

  Future<void> _fetchBalance() async {
    final walletAddress = ReownHelper().getWalletAddress();
    if (walletAddress == null) {
      if (mounted)
        setState(() {
          _usdcBalance = 0.0;
        });
      return;
    }
    try {
      final contract = DeployedContract(
        ContractAbi.fromJson(
          '''
          [
            {
              "constant": true,
              "inputs": [
                {
                  "name": "account",
                  "type": "address"
                }
              ],
              "name": "balanceOf",
              "outputs": [
                {
                  "name": "",
                  "type": "uint256"
                }
              ],
              "payable": false,
              "stateMutability": "view",
              "type": "function"
            }
          ]
          ''',
          "USDC",
        ),
        EthereumAddress.fromHex(usdcContractAddress),
      );

      final balanceFunction = contract.function('balanceOf');

      final result = await _web3client.call(
        contract: contract,
        function: balanceFunction,
        params: [EthereumAddress.fromHex(walletAddress)],
      );

      BigInt rawBalance = result[0] as BigInt;
      if (mounted)
        setState(() {
          _usdcBalance = rawBalance / BigInt.from(1e6);
        });
    } catch (e) {
      debugPrint("Error fetching USDC balance: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) =>
              AppGradients.primary.createShader(
                Rect.fromLTWH(0, 0, bounds.width, bounds.height),
              ),
          child: const Text("\$", style: TextStyle(fontSize: 64))),
      Text(NumberFormat("#,##0", "en_US").format(_usdcBalance.truncate()),
          style: const TextStyle(
              fontSize: 64,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700)),
      Text(".${_usdcBalance.toStringAsFixed(2).split('.')[1]}",
          style: const TextStyle(
              fontSize: 48,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600))
    ]);
  }
}
