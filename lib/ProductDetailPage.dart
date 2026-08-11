import 'package:flipkartclone/shop_page.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';



class ProductDetailPage extends StatefulWidget {
  final Map<String, dynamic> product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {


  void _showFullScreenImageViewer(int initialIndex) {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Colors.black,
              insetPadding: EdgeInsets.zero,
              child: Stack(
                alignment: Alignment.topRight,
                children: [
                  PhotoViewGallery.builder(
                    itemCount: widget.product['images'].length,
                    pageController: PageController(initialPage: initialIndex),
                    onPageChanged: (index) {
                      setState(() {
                        _currentImageIndex = index;
                      });
                    },
                    builder: (context, index) {
                      return PhotoViewGalleryPageOptions(
                        imageProvider:
                        NetworkImage(widget.product['images'][index]),
                        minScale: PhotoViewComputedScale.contained,
                        maxScale: PhotoViewComputedScale.covered * 3,
                      );
                    },
                    backgroundDecoration: const BoxDecoration(color: Colors.black),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 30.0, right: 10),
                    child: IconButton(
                      icon: Icon(Icons.close, color: Colors.white, size: 30),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  final NavigationController controller = Get.find();
  final PageController _pageController = PageController();
  int _currentImageIndex = 0;




  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();

    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);

  }

  late Razorpay _razorpay;

  void openCheckout() {
    var options = {
      'key': 'rzp_test_RA54ObdRHkJ0JF',
      'amount':(widget.product!['price'] * 100).toInt(),
      'name': 'Payment',
      'description': 'Payment for your order',
      'prefill': {
        'contact': '9999999999',
        'email': 'test@gmail.com',
      },
      'external': {
        'wallets': ['paytm']
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error: $e');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("SUCCESS: ${response.paymentId}")),
    );

  }

  void _handlePaymentError(PaymentFailureResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("ERROR: ${response.code} | ${response.message}")),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("EXTERNAL WALLET: ${response.walletName}")),
    );
  }

  @override
  void dispose() {
    super.dispose();
    _razorpay.clear();
  }

  @override
  Widget build(BuildContext context) {
    var reviews = List<Map<String, dynamic>>.from(widget.product['reviews']);
    var tags = List<String>.from(widget.product['tags']);
    var dimensions = widget.product['dimensions'];



    return Scaffold(
      appBar: AppBar(title: Text(widget.product['title'])),
      body:

      SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child:
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.product!['images'] != null &&
                  widget.product!['images'] is List &&
                  widget.product!['images'].isNotEmpty)
                Column(
                  children: [
                    SizedBox(
                      height: 300,
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: widget.product!['images'].length,
                        onPageChanged: (index) {
                          setState(() {
                            _currentImageIndex = index;
                          });
                        },
                        itemBuilder: (context, index) {
                          return GestureDetector(
                            onTap: () {
                              _showFullScreenImageViewer(index); // <-- Zoom dialog
                            },
                            child: Image.network(
                              widget.product!['images'][index],
                              fit: BoxFit.cover,
                              width: double.infinity,
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(height: 10),
                    SmoothPageIndicator(
                      controller: _pageController,
                      count: widget.product['images'].length,
                      effect: WormEffect(
                        dotHeight: 8,
                        dotWidth: 8,
                        activeDotColor: Colors.blue,
                      ),
                    ),
                  ],
                ),



              SizedBox(height: 28),
              Text(
                widget.product['title'],
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),

              Row(
                children: [
                  Icon(Icons.star, size: 20,color: Colors.green,),
                  Icon(Icons.star, size: 20,color: Colors.green),
                  Icon(Icons.star, size: 20,color: Colors.green),
                  Icon(Icons.star_border_outlined, size: 20,color: Colors.green),
                  Icon(Icons.star_border_outlined, size: 20,color: Colors.green),
                  SizedBox(width: 6),
                  Text(widget.product["rating"].toString(),style: TextStyle(color: Colors.green, fontSize: 15)),
                  SizedBox(width: 11,),
                  Text("Excellent 4,812 rating",style: TextStyle(color: Colors.blue,fontSize: 10),)
                ],
              ),
              SizedBox(height: 8),
              Text("Price"),
              Row(
                children: [
                  SizedBox(height: 4,),
                  Icon(Icons.arrow_downward, size: 10, color: Colors.green),
                  Text("28%",
                      style: TextStyle(color: Colors.green, fontSize: 10)),
                  SizedBox(width: 2),
                  Text(
                    "\$999",
                    style: TextStyle(
                        decoration: TextDecoration.lineThrough,
                        color: Colors.grey),
                  ),
                  SizedBox(width: 2),
                  Text(
                    "\$${widget.product['price'].toString()}",
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.black,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(widget.product['description'], style: TextStyle(
                  fontSize: 12,
                  color: Colors.black,
                  fontWeight: FontWeight.bold),),
              SizedBox(height: 8,),

              Text("Brand: ${widget.product['brand']}",),
              Text("SKU: ${widget.product['sku']}"),
              SizedBox(height: 12,),
              Wrap(
                spacing: 8,
                children: tags.map((tag) => Chip(label: Text(tag))).toList(),
              ),
              SizedBox(height: 12,),

              Text("Stock: ${widget.product['stock']}"),
              Text("Availability: ${widget.product['availabilityStatus']}"),
              SizedBox(height: 12),
              Text("Dimensions (W x H x D): "
                  "${dimensions['width']}"
                  " x ${dimensions['height']} x ${dimensions['depth']}"),
              Text("Weight: ${widget.product['weight']} kg"),
              SizedBox(height: 14),

              Text("Warranty: ${widget.product['warrantyInformation']}"),
              Text("Shipping: ${widget.product['shippingInformation']}"),
              SizedBox(height: 15),
              Text("Return Policy: ${widget.product['returnPolicy']}"),
              Text("Minimum Order Quantity: ${widget.product['minimumOrderQuantity']}"),
              SizedBox(height: 20,),

              const Text("Reviews", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              ...reviews.map((review) => ListTile(
                title: Text(review['reviewerName']),
                subtitle: Text(review['comment']),
                trailing: Text("${review['rating']} ⭐"),
              )),
              SizedBox(height: 15),
              Center(
                child: Column(
                  children: [
                    const Text("Scan QR for More Info"),
                    const SizedBox(height: 8),
                    Image.network(widget.product['meta']['qrCode'], height: 100),
                  ],
                ),
              ),
              SizedBox(height: 25,),



              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      await controller.addToCart(widget.product);
                      controller.changePage(1, controller.products, controller.categories);
                      Get.snackbar("Added", "Product added to cart",
                          snackPosition: SnackPosition.BOTTOM);
                      Get.back();
                    },
                    child:
                    Container(
                        height: 50,
                        width: 85,
                        child: Center(child: Text("Add to Cart",style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold,color: Colors.blueAccent)))),
                  ),

                  ElevatedButton(onPressed: (){
                   openCheckout();

    },
                  child: const Text("Pay with Razorpay",style: TextStyle(color: Colors.blueAccent ),))],
              )
            ],
          ),
        ),
      ),
    );
  }
}
