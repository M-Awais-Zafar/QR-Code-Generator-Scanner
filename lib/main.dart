import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:gal/gal.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'widgets/debug_info_widget.dart';
import 'widgets/scan_result_widget.dart';
import 'widgets/unsupported_platform_widget.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize();
  zx.setLogEnabled(kDebugMode);
  // print zxing version
  debugPrint('ZXing version:  ${zx.version()}');
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Flutter Zxing Example',
      debugShowCheckedModeBanner: false,
      home: DemoPage(),
    );
  }
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  Uint8List? createdCodeBytes;

  Code? result;
  Codes? multiResult;

  bool isMultiScan = false;

  bool showDebugInfo = true;
  int successScans = 0;
  int failedScans = 0;

  BannerAd? _bannerAd;
  bool _isBannerLoaded = false;

  InterstitialAd? _interstitialAd;
  bool _isInterstitialLoaded = false;

  final String _bannerAdUnitId = kIsWeb
      ? ''
      : Platform.isAndroid
          ? 'ca-app-pub-1516426954575050/7176227218'
          : 'ca-app-pub-1516426954575050/7176227218';

  final String _interstitialAdUnitId = kIsWeb
      ? ''
      : Platform.isAndroid
          ? 'ca-app-pub-1516426954575050/5034247201'
          : 'ca-app-pub-1516426954575050/5034247201';

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
    _loadInterstitialAd();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _interstitialAd?.dispose();
    super.dispose();
  }

  void _loadBannerAd() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
        },
      ),
    )..load();
  }

  void _loadInterstitialAd() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
      return;
    }
    InterstitialAd.load(
      adUnitId: _interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoaded = true;
        },
        onAdFailedToLoad: (LoadAdError error) {
          _interstitialAd = null;
          _isInterstitialLoaded = false;
        },
      ),
    );
  }

  void _showInterstitialAd() {
    if (_isInterstitialLoaded && _interstitialAd != null) {
      _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose();
          _loadInterstitialAd();
        },
        onAdFailedToShowFullScreenContent: (ad, error) {
          ad.dispose();
          _loadInterstitialAd();
        },
      );
      _interstitialAd!.show();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCameraSupported = defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: TabBar(
            onTap: (index) {
              _showInterstitialAd();
            },
            tabs: const [
              Tab(text: 'Scan Code'),
              Tab(text: 'Create Code'),
            ],
          ),
        ),
        body: TabBarView(
          physics: const NeverScrollableScrollPhysics(),
          children: [
            if (kIsWeb)
              const UnsupportedPlatformWidget()
            else if (!isCameraSupported)
              const Center(
                child: Text('Camera not supported on this platform'),
              )
            else if (result != null && result?.isValid == true)
              ScanResultWidget(
                result: result,
                onScanAgain: () => setState(() => result = null),
              )
            else
              Column(
                children: [
                  if (_bannerAd != null && _isBannerLoaded)
                    Container(
                      alignment: Alignment.center,
                      width: _bannerAd!.size.width.toDouble(),
                      height: _bannerAd!.size.height.toDouble(),
                      child: AdWidget(ad: _bannerAd!),
                    ),
                  Expanded(
                    child: Stack(
                      children: [
                        ReaderWidget(
                          onScan: _onScanSuccess,
                          onScanFailure: _onScanFailure,
                          onMultiScan: _onMultiScanSuccess,
                          onMultiScanFailure: _onMultiScanFailure,
                          onMultiScanModeChanged: _onMultiScanModeChanged,
                          onControllerCreated: _onControllerCreated,
                          isMultiScan: isMultiScan,
                          cropPercent: 0.5,
                          verticalCropOffset: 0,
                          horizontalCropOffset: 0,
                          tryInverted: true,
                          onActionSecondButton: () {
                            setState(() {
                              showDebugInfo = !showDebugInfo;
                            });
                          },
                          actionSecondButtonIcon: const Icon(Icons.info_outline),
                          tryDownscale: true,
                          maxNumberOfSymbols: 5,
                          scanDelay:
                              Duration(milliseconds: isMultiScan ? 50 : 500),
                          resolution: ResolutionPreset.high,
                          lensDirection: CameraLensDirection.back,
                          flashOnIcon: const Icon(Icons.flash_on),
                          flashOffIcon: const Icon(Icons.flash_off),
                          flashAlwaysIcon: const Icon(Icons.flash_on),
                          flashAutoIcon: const Icon(Icons.flash_auto),
                          galleryIcon: const Icon(Icons.photo_library),
                          toggleCameraIcon: const Icon(Icons.switch_camera),
                          actionButtonsBackgroundBorderRadius:
                              BorderRadius.circular(10),
                          actionButtonsBackgroundColor:
                              Colors.black.withValues(alpha: 0.5),
                        ),
                        if (showDebugInfo)
                          DebugInfoWidget(
                            successScans: successScans,
                            failedScans: failedScans,
                            error:
                                isMultiScan ? multiResult?.error : result?.error,
                            duration: isMultiScan
                                ? multiResult?.duration ?? 0
                                : result?.duration ?? 0,
                            onReset: _onReset,
                            imageBytes: !isMultiScan && result?.imageBytes != null
                                ? pngFromBytes(
                                    result?.imageBytes ?? Uint8List(0),
                                    result?.imageWidth ?? 0,
                                    result?.imageHeight ?? 0,
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            if (kIsWeb)
              const UnsupportedPlatformWidget()
            else
              SingleChildScrollView(
                child: Column(
                  children: [
                    WriterWidget(
                      messages: const Messages(
                        createButton: 'Create Code',
                      ),
                      onSuccess: (result, bytes) {
                        setState(() {
                          createdCodeBytes = bytes;
                        });
                      },
                      onError: (error) {
                        _showMessage(context, 'Error: $error');
                      },
                    ),
                    if (createdCodeBytes != null) ...[
                      Image.memory(createdCodeBytes ?? Uint8List(0)),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          IconButton(
                            onPressed: _downloadCode,
                            icon: const Icon(Icons.download),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.blue.withValues(alpha: 0.1),
                              padding: const EdgeInsets.all(12),
                            ),
                          ),
                          IconButton(
                            onPressed: _shareCode,
                            icon: const Icon(Icons.share),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.blue.withValues(alpha: 0.1),
                              padding: const EdgeInsets.all(12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _downloadCode() async {
    if (createdCodeBytes != null) {
      try {
        final tempDir = await getTemporaryDirectory();
        final file = await File('${tempDir.path}/qr_code.png').create();
        await file.writeAsBytes(createdCodeBytes!);
        await Gal.putImage(file.path);
        if (mounted) {
          _showMessage(context, 'Image saved to gallery');
        }
      } catch (e) {
        if (mounted) {
          _showMessage(context, 'Error saving image: $e');
        }
      }
    }
  }

  void _shareCode() async {
    if (createdCodeBytes != null) {
      try {
        final tempDir = await getTemporaryDirectory();
        final file = await File('${tempDir.path}/qr_code.png').create();
        await file.writeAsBytes(createdCodeBytes!);
        await Share.shareXFiles([XFile(file.path)], text: 'Check out my QR Code!');
      } catch (e) {
        if (mounted) {
          _showMessage(context, 'Error sharing image: $e');
        }
      }
    }
  }

  void _onControllerCreated(CameraController? controller, Exception? error) {
    if (error != null) {
      // Handle permission or unknown errors
      _showMessage(context, 'Error: $error');
    }
  }

  void _onScanSuccess(Code? code) {
    setState(() {
      successScans++;
      result = code;
    });
  }

  void _onScanFailure(Code? code) {
    setState(() {
      failedScans++;
      result = code;
    });
    if (code?.error?.isNotEmpty == true) {
      _showMessage(context, 'Error: ${code?.error}');
    }
  }

  void _onMultiScanSuccess(Codes codes) {
    setState(() {
      successScans++;
      multiResult = codes;
    });
  }

  void _onMultiScanFailure(Codes result) {
    setState(() {
      failedScans++;
      multiResult = result;
    });
    if (result.codes.isNotEmpty == true) {
      _showMessage(context, 'Error: ${result.codes.first.error}');
    }
  }

  void _onMultiScanModeChanged(bool isMultiScan) {
    setState(() {
      this.isMultiScan = isMultiScan;
    });
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _onReset() {
    setState(() {
      successScans = 0;
      failedScans = 0;
    });
  }
}
