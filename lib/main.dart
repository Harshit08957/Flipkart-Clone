import 'dart:async';
import 'package:flipkartclone/shop_page.dart';
import 'package:get/get.dart';
import 'package:flutter/material.dart';


void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flipkart',
      home:MyHomePage(title: "Flipkart")
    );
  }
}


class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  @override
  void initState() {
    super.initState();
    Timer(Duration(seconds: 3),(){
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context)=>ShopPage()));
    });
  }



  @override
  Widget build(BuildContext context) {

    return Scaffold(backgroundColor: Colors.yellow,
      body:
      Center(
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(image: AssetImage("assets/images/img.png",),)
          ),
        ),
      ) // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}
