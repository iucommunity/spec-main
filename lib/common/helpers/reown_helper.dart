import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:reown_appkit/reown_appkit.dart';

class ReownHelper {
  ReownHelper._internal();
  static final ReownHelper _instance = ReownHelper._internal();
  late ReownAppKitModal appKitModal;
  late PairingMetadata pairingMetadata;
  factory ReownHelper() {
    return _instance;
  }

  SIWEConfig _siweConfig() => SIWEConfig(
        getNonce: () async {
          try {
            final result = await FirebaseFunctions.instance
                .httpsCallable('getNonce')
                .call();
            debugPrint('-----------get nonce success');
            return result.data;
          } catch (error) {
            debugPrint('[SIWEConfig] getNonce error: $error');
            return '';
          }
        },
        getMessageParams: () async {
          debugPrint('[SIWEConfig] getMessageParams()');
          final url = pairingMetadata.url;
          final uri = Uri.parse(url);
          debugPrint('-----------param success');
          return SIWEMessageArgs(
              // exp: DateTime(9000).toIso8601String(),
              domain: uri.authority,
              uri: 'https://${uri.authority}/login',
              statement: 'Welcome to AppKit $packageVersion for Flutter.',
              methods: MethodsConstants.allMethods);
        },
        createMessage: (SIWECreateMessageArgs args) {
          final splits = args.address.split(':');
          splits.last = EthereumAddress.fromHex(splits.last).eip55With0x;
          debugPrint('-----------create success');
          return SIWEUtils.formatMessage(
              args.copyWith(address: splits.join(':')));
        },
        verifyMessage: (SIWEVerifyMessageArgs args) async {
          try {
            await FirebaseFunctions.instance
                .httpsCallable('verify')
                .call(args.toJson());
            debugPrint('-----------verified success');
            return true;
          } catch (e) {
            debugPrint('[SIWEConfig] verifyMessage error: $e');
            return false;
          }
        },
        getSession: () async {
          try {
            final result = await FirebaseFunctions.instance
                .httpsCallable('getSession')
                .call();
            final address = result.data['wallet_address'];
            final chainId = dotenv.env['CHAIN_ID'];
            debugPrint('-----------session success');
            return SIWESession(address: address, chains: [chainId!]);
          } catch (error) {
            debugPrint('[SIWEConfig] getSession error: $error');
            return null;
          }
        },
        signOut: () async {
          try {
            await FirebaseFunctions.instance.httpsCallable('signOut').call();
            return true;
          } catch (error) {
            debugPrint('[SIWEConfig] signOut error: $error');
            return false;
          }
        },
        signOutOnDisconnect: true,
        signOutOnAccountChange: true,
        signOutOnNetworkChange: false,
      );

  String _universalLink() {
    Uri link = Uri.parse('https://spectraven.com');
    return link.toString();
  }

  Redirect _constructRedirect() {
    return Redirect(
      native: 'spectraven://',
      universal: _universalLink(),
    );
  }

  Future<void> initializeAppKit(BuildContext context,
      {Function(ModalError)? onModalError,
      Function(ModalDisconnect)? onModalDisconnect,
      Function(ModalConnect)? onModalConnect,
      Function(ModalConnect)? onModalUpdate}) async {
    pairingMetadata = PairingMetadata(
      name: 'SpectraVen',
      description: 'Event Planning App',
      url: _universalLink(),
      redirect: _constructRedirect(),
      icons: [
        'https://www.chaparral.ai/_next/static/media/speed3.f6f8d937.png'
      ],
    );
    final allNamespaces = ReownAppKitModalNetworks.getAllSupportedNamespaces();
    for (var ns in allNamespaces) {
      if (ns != 'eip155') {
        ReownAppKitModalNetworks.removeSupportedNetworks(ns);
      }
    }
    appKitModal = ReownAppKitModal(
        disconnectOnDispose: false,
        context: context,
        projectId: dotenv.env['APPKIT_PROJECT_ID'],
        metadata: pairingMetadata,
        logLevel: LogLevel.all,
        featuresConfig: FeaturesConfig(showMainWallets: true, socials: [
          // AppKitSocialOption.Apple,
          // AppKitSocialOption.Discord,
          // AppKitSocialOption.Farcaster,
          // AppKitSocialOption.X
        ]),
        // optionalNamespaces: {
        //   'eip155': RequiredNamespace.fromJson({
        //     'chains': [
        //       '80002',
        //     ], // Only Polygon (format: chainId without 'eip155:')
        //     'methods': NetworkUtils.defaultNetworkMethods['eip155']!
        //         .toList(), // Default EVM methods (e.g., personal_sign)
        //     'events': NetworkUtils.defaultNetworkEvents['eip155']!
        //         .toList(), // Default events (e.g., chainChanged)
        //   }),
        // },
        siweConfig: _siweConfig(),
        excludedWalletIds: {
          'a797aa35c0fadbfc1a53e7f675162ed5226968b44a19ee3d24385c64d1d3c393',
          '1ca0bdd4747578705b1939af023d120677c64fe6ca76add81fda36e350605e79'
        });
    if (onModalError != null) {
      appKitModal.onModalError.subscribe(onModalError);
    }
    if (onModalDisconnect != null) {
      appKitModal.onModalDisconnect.subscribe(onModalDisconnect);
    }
    if (onModalConnect != null) {
      appKitModal.onModalConnect.subscribe(onModalConnect);
    }
    if (onModalUpdate != null) {
      appKitModal.onModalUpdate.subscribe(onModalUpdate);
    }
    await appKitModal.init();
    // DeepLinkHandler.init(appKitModal);
    // DeepLinkHandler.checkInitialLink();
  }

  String? getWalletAddress() {
    try {
      return appKitModal.session!.getAddress('eip155');
    } catch (e) {
      return null;
    }
  }

  void dispose() {
    appKitModal.onModalError.unsubscribeAll();
    appKitModal.onModalConnect.unsubscribeAll();
    appKitModal.onModalDisconnect.unsubscribeAll();
    appKitModal.onModalUpdate.unsubscribeAll();
    appKitModal.dispose();
  }
}
