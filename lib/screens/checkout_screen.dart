import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:razorpay/config/razorpay_config.dart';
import 'package:razorpay/services/razorpay_service.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../models/cart_item.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.cartItem});

  final CartItem cartItem;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}



class _CheckoutScreenState extends State<CheckoutScreen> {
  //formkey

  final _formKey = GlobalKey<FormState>();
  //name
  final _nameController = TextEditingController(text: 'KicksLab');
  //email
  final _emailController = TextEditingController(text: "kicklab@gmail.com");
  //phone
  final _phoneController = TextEditingController(text: "9876543210");

  late final Razorpay _razorpay;
  bool _isProcessing = false;
  bool _createOrderViaApi = true;
  String? _activeOrderId;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

  }

  @override
  void dispose() {
    _razorpay.clear();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }


  //Startpayment

  Future<void> _startPayment() async
  {
    if(!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isProcessing = true;
      _activeOrderId = null;
    });

    try{
      String? orderId;
      if(_createOrderViaApi)
      {
        try
        {
          orderId = await RazorpayService.createOrder(
              amountInPaise: widget.cartItem.totalPaise,
              receipt: 'Rcpt_${DateTime.now().millisecondsSinceEpoch}');
          _activeOrderId = orderId;
        }
        catch(e)
        {
          if(mounted)
          {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
              "Order API skipped ($e). Proceeding with direct checkout",
            )
            )
            );
          }
        }
      }
       final options = <String, dynamic>{
        "key" : RazorpayConfig.keyId,
        "amount" : widget.cartItem.totalPaise,
        "currency" : RazorpayConfig.currency,
        "name" : RazorpayConfig.merchantName,
        "description" : "Payment for ${widget.cartItem.product.name}",
        "order_id" : ? orderId,
        "prefill" : {
          "name" : _nameController.text.trim(),
          "email" : _emailController.text.trim(),
          "contact" : _phoneController.text.trim(),
        },
         'notes':
         {
           'product_id': widget.cartItem.product.id,
           'size': 'UK${widget.cartItem.selectedSize}'
         },
         'theme':
         {
           'color' : "#111111"
         },

      };
      _razorpay.open(options);

      } on MissingPluginException{
      //_showUnsupoortedPlatformDialog();
    } on UnimplementedError
    {
      //
      if(kIsWeb ||
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS)
      {
        //
      }else
      {
        if(mounted){
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
            'Unable to open Razorpay checkout.'
          )
          )
          );
        }
      }
    }

    finally {
      if(mounted)
      {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response){
    final paymentId = response.paymentId ?? 'N/A';
    final orderId = response.orderId ?? _activeOrderId;
    final signature = response.signature;


    if(orderId != null && signature != null && signature.isNotEmpty)
    {
      RazorpayService.verifySignature(
          orderId: orderId,
          paymentId: paymentId,
          signature: signature);
    }
    if(!mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
        SnackBar(content: Text(
      'Payment Successful ($paymentId)'
    )
    )
    );

  }

  void _handlePaymentError(PaymentFailureResponse response)
  {
    if(!mounted) return;

    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
        SnackBar(content: Text(
          "Payment Failed (${response.code})"
            )
        )
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response)
  {
    if(!mounted) return;
    ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
        SnackBar(content: Text(
            "External Wallet Selected : ${response.walletName ?? "Unknown"}")
        )
    );

  }

  void _showUnsupportedPlatformDialog()
  {
    if(!mounted) return;
    showDialog<void>
      (context: context,
        builder: (ctx) =>AlertDialog(
          title: Text("Native Mobile Plugin Notice."),
          content: Text("Razorpay_Flutter opens Native Razorpay SDK on Android and iOS, devices/emulator"
        ),
          actions: [
            TextButton(
                onPressed: Navigator.of(context).pop, child: Text("OK"))
          ],
        ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(

    );
  }
}
