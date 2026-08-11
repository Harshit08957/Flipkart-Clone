import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:molten_navigationbar_flutter/molten_navigationbar_flutter.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'ProductDetailPage.dart';

class NavigationController extends GetxController {


  void incrementQuantity(int productId) {
    final index = localCartProducts.indexWhere((item) => item['id'] == productId);
    if (index != -1) {
      localCartProducts[index]['quantity'] += 1;
      localCartProducts[index]['total'] =
          localCartProducts[index]['quantity'] * localCartProducts[index]['price'];
      localCartProducts.refresh(); // Notify UI
    }
  }

  void decrementQuantity(int productId) {
    final index = localCartProducts.indexWhere((item) => item['id'] == productId);
    if (index != -1) {
      if (localCartProducts[index]['quantity'] > 1) {
        localCartProducts[index]['quantity'] -= 1;
        localCartProducts[index]['total'] =
            localCartProducts[index]['quantity'] * localCartProducts[index]['price'];
      } else {
        localCartProducts.removeAt(index); // Remove item if quantity is 1
      }
      localCartProducts.refresh(); // Notify UI
    }
  }


  String formatCategoryName(String category) {
    return category
        .split('-')
        .map((word) => word.isNotEmpty ? word[0].toUpperCase() + word.substring(1) : "")
        .join(" ");
  }



  var localCartProducts = <Map<String, dynamic>>[].obs;
  var selectedIndex = 0.obs;
  var products = <dynamic>[].obs;
  var fullCategories = [].obs;
  var isLoading = true.obs;
  var posts = <dynamic>[].obs;
  var categories = <String>[].obs;
  var slugs = <String>[].obs;
  var selectedCategory = 'all'.obs;
  var isInitialLoad = true.obs;
  var userInitiatedSearch = false.obs;
  var showShimmer = false.obs;
  var shimmerType = "grid".obs;
  var userCart = {}.obs;



  @override
  void onInit() {
    super.onInit();
    fetchCategories();
    fetchProduct();
    fetchCartById(1);
  }

  void changePage(int index, dynamic products, dynamic categories) {
    print("Switching to tab: $index"); // Debug line
    selectedIndex.value = index;
    if (index == 0 && products.isEmpty) {
      fetchProduct();
    } else if (index == 1){
      fetchCartById(1);
    }
  }


  Future<void> fetchProduct() async {
    shimmerType.value = "grid";
    showShimmer.value = true;
    isLoading.value = true;

    final url = Uri.parse('https://dummyjson.com/products?limit=1000');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        posts.assignAll(data["products"]);
      }
    } finally {
      isLoading.value = false;
      showShimmer.value = false;
    }
  }

  Future<void> fetchCategories() async {
    isLoading.value = true;
    final url = Uri.parse('https://dummyjson.com/products/categories');

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data is List && data.isNotEmpty && data.first is Map) {
          final List<String> names = data.map<String>((e) => e['name'].toString()).toList();
          final List<String> slug = data.map<String>((e) => e['slug'].toString()).toList();
          categories.assignAll(names);
          slugs.assignAll(slug);
          fullCategories.assignAll(names);
        } else {
          categories.assignAll(List<String>.from(data));
          fullCategories.assignAll(List<String>.from(data));
        }

        categories.insert(0, 'all');
        slugs.insert(0, 'all');
      }
    } catch (e) {
      log("❌ Exception: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchProductsByCategory(String category) async {
    shimmerType.value = "list"; // 👈 use different shimmer
    showShimmer.value = true;
    isLoading.value = true;

    try {
      Uri url;
      if (category.toLowerCase() == 'all') {
        url = Uri.parse('https://dummyjson.com/products?limit=1000');
      } else {
        url = Uri.parse('https://dummyjson.com/products/category/${Uri.encodeComponent(category)}?limit=1000');
      }

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        posts.assignAll(data["products"]);
      }
    } finally {
      isLoading.value = false;
      showShimmer.value = false;
    }
  }

  Future<void> searchProducts(String query) async {
    isLoading.value = true;
    userInitiatedSearch.value = true;
    isInitialLoad.value = false;

    try {
      if (query.trim().isEmpty) {
        await fetchProductsByCategory('all');
        return;
      }

      final url = Uri.parse('https://dummyjson.com/products/search?q=${Uri.encodeComponent(query)}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        posts.assignAll(data["products"]);
        log("🔍 Search results for \"$query\": ${posts.length}");
      } else {
        log("❌ Search error: ${response.statusCode}");
      }
    } catch (e) {
      log("❌ Search exception: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchCartById(int cartId) async {
    isLoading.value = true;
    try {
      final url = Uri.parse('https://dummyjson.com/carts/$cartId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        userCart.value = data;
        log("🛒 Cart fetched: $data");
      } else {
        log("❌ Failed to fetch cart: ${response.statusCode}");
      }
    } catch (e) {
      log("❌ Exception fetching cart: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> addToCart(Map<String, dynamic> product, {int quantity = 1}) async {
    isLoading.value = true;
    try {
      final index = localCartProducts.indexWhere((p) => p['id'] == product['id']);
      if (index != -1) {
        localCartProducts[index]['quantity'] += quantity;
        localCartProducts[index]['total'] =
            localCartProducts[index]['quantity'] * localCartProducts[index]['price'];
      } else {
        final cartItem = {
          "id": product['id'],
          "title": product['title'],
          "price": product['price'],
          "quantity": quantity,
          "total": quantity * product['price'],
        };
        localCartProducts.add(cartItem);
      }

      localCartProducts.refresh();

      Get.snackbar("Success", "Product added to cart",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green,
          colorText: Colors.white);
    } catch (e) {
      log("❌ Exception adding to cart: $e");
      Get.snackbar("Error", "Something went wrong",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red,
          colorText: Colors.white);
    } finally {
      isLoading.value = false;
    }
  }



}

class ShopPage extends StatefulWidget {

  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();

  final TextEditingController searchController = TextEditingController();

  final NavigationController controller = Get.put(NavigationController());

  @override
  Widget build(BuildContext context) {
    return Obx(()=>
        SafeArea(
          child: Scaffold(
            body: getWidget(controller.selectedIndex.value),
            bottomNavigationBar: MoltenBottomNavigationBar(
              barColor: Colors.white,
              selectedIndex: controller.selectedIndex.value,
              onTabChange: (index) => controller.changePage(index, controller.products, controller.categories, ),
              domeHeight: 30,
              domeCircleColor: Colors.black,
              borderRaduis: BorderRadius.vertical(top: Radius.circular(25)),
              tabs: [
                MoltenTab(
                  icon: Icon(
                    Icons.home,
                    color: controller.selectedIndex.value == 0
                        ? Colors.white
                        : Colors.blueGrey,
          
                    size: 40,
                  ),
                  title:  Text('Home',
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                MoltenTab(
                  icon: Icon(
                    Icons.card_travel_rounded,
                    color: controller.selectedIndex.value == 1
                        ? Colors.white
                        : Colors.blueGrey,
                    size: 40,
                  ),
                  title:  Text('My cart',
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                MoltenTab(
                  icon: Icon(
                    Icons.person,
                    color: controller.selectedIndex.value == 2
                        ? Colors.white
                        : Colors.blueGrey,
                    size: 40,
                  ),
                  title: Text('Account',
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
    );
  }

  Widget getWidget(int index) {
    switch (index) {
      case 0:
        return page1();
      case 1:
        return page2();
      case 2:
        return page3();
      default:
        return page1();
    }
  }

  Widget page1() {
    return Obx(() {
      if (controller.posts.isEmpty && controller.userInitiatedSearch.value) {
        return Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.search_off, size: 80, color: Colors.grey),
                SizedBox(height: 10),
                Text(
                  "No products match your search.",
                  style: TextStyle(fontSize: 18, color: Colors.black54),
                ),
              ],
            ),
          ),
        );
      }
      else {
        return
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child:
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.blue.shade500,
                          Colors.blue.shade300,
                          Colors.blue.shade300,
                          Colors.blueAccent.shade100,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: const BorderRadius.only(
                        bottomRight: Radius.circular(40),
                        bottomLeft: Radius.circular(40),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Flipkart",style: TextStyle(fontSize: 20,color: Colors.white,fontWeight: FontWeight.bold),),
                              Icon(Icons.notifications,color: Colors.white,size: 24,)
                            ],
                          ),
                          SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.location_on_sharp),
                              SizedBox(width: 12,),
                              Text("Select Delivery location",style: TextStyle(color: Colors.white),)
                            ],
                          ),
                          SizedBox(height: 20),
                          TextField(
                            controller: searchController,
                            onSubmitted: (value) {
                              controller.searchProducts(value);
                            },
                            decoration: InputDecoration(
                              hintText: "Enter product name...",
                              hintStyle: TextStyle(color: Colors.white),
                              filled: true,
                              fillColor: Colors.white24,
                              prefixIcon: const Icon(Icons.search, color: Colors.white),
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.clear, color: Colors.white),
                                onPressed: () {
                                  searchController.clear();
                                  controller.fetchProductsByCategory('all'); // Reset
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            style: const TextStyle(color: Colors.black),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(height: 20),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        Text(
                          "Popular Categories",
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                            fontSize: 25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    child: Obx(() =>
                        SizedBox(
                          height: 45,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: controller.categories.length,
                            itemBuilder: (_, index) {
                              String category = controller.categories[index];
                              String slug = controller.slugs[index];
                              bool isSelected = controller.selectedCategory.value == category;

                              return GestureDetector(
                                onTap: () {
                                  controller.showShimmer.value=true;
                                  controller.selectedCategory.value = category;
                                  controller.fetchProductsByCategory(slug);
                                },
                                child: Card(
                                  color: isSelected ? Colors.blueGrey : Colors.white,
                                  elevation: 4,
                                  margin: EdgeInsets.symmetric(horizontal: 8),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    child: Row(
                                      children: [
                                        Icon(Icons.category,
                                            color: isSelected ? Colors.white : Colors.blue),
                                        SizedBox(width: 8),
                                        Text(
                                          controller.formatCategoryName(category),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: isSelected ? Colors.white : Colors.black87,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        )),
                  ),
                ),
                SliverToBoxAdapter(child: SizedBox(height: 20)),

                // SliverList for posts
                Obx(() {
                  if (controller.showShimmer.value) {
                    // Show shimmer only
                    return SliverToBoxAdapter(
                      child: SizedBox(
                        height: 400,
                        child: controller.shimmerType.value == "grid"
                            ? _buildShimmerGrid()
                            : _buildShimmerList(),
                      ),
                    );
                  } else {
                    // Show actual list
                    return SliverList.separated(
                      itemCount: controller.posts.length,
                      separatorBuilder: (_, __) => Divider(height: 5, color: Colors.grey),
                      itemBuilder: (context, index) {
                        var post = controller.posts[index];
                        return
                          InkWell(
                            onTap: () {
                              Get.to(() => ProductDetailPage(product: post));
                            },

                            child:
                            Padding(
                              padding: EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  // Product Image
                                  Container(
                                    height: 290,
                                    width: 140,
                                    decoration: BoxDecoration(
                                      color: Colors.white70,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Card(
                                      elevation: 8,
                                      child: Image.network(
                                        post["images"][0],
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 20),

                                  // Product Details
                                  Expanded(
                                    child: Container(
                                      height: 290,
                                      padding: EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.white12,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [

                                          SizedBox(height: 17),
                                          Text(
                                            post['title'].toString(),
                                            style: TextStyle(
                                                fontSize: 14,
                                                color: Colors.blue,
                                                fontWeight: FontWeight.bold),
                                            overflow: TextOverflow.ellipsis,
                                            maxLines: 2,
                                          ),
                                          SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(Icons.star, size: 15),
                                              Icon(Icons.star, size: 15),
                                              Icon(Icons.star, size: 15),
                                              Icon(Icons.star_border_outlined, size: 15),
                                              Icon(Icons.star_border_outlined, size: 15),
                                              SizedBox(width: 4),
                                              Text("(2979)"),
                                            ],
                                          ),
                                          SizedBox(height: 5),
                                          Row(
                                            children: [
                                              Icon(Icons.arrow_downward, size: 4, color: Colors.green),
                                              Text("28%",
                                                  style: TextStyle(color: Colors.green, fontSize: 10)),

                                              Text(
                                                "\$9999",
                                                style: TextStyle(
                                                    decoration: TextDecoration.lineThrough,
                                                    color: Colors.grey),
                                              ),

                                              Text(
                                                "\$${post['price'].toString()}",
                                                style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.black,
                                                    fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 8),
                                          Text(
                                            post['description'].toString(),
                                            style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.black,
                                                fontWeight: FontWeight.bold),
                                            maxLines: 4,
                                            overflow: TextOverflow.ellipsis,
                                          ),

                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                      },
                    );
                  }
                })

              ],
            ),
          );
      }
    });
  }


  Widget page2() {
    return Obx(() {
      if (controller.localCartProducts.isEmpty) {
        return Center(child: Text("Cart is empty"));
      }

      return SafeArea(
        child: Scaffold(
          appBar: AppBar(title: Text("My Cart")),
          body: ListView.builder(
            itemCount: controller.localCartProducts.length,
            itemBuilder: (_, index) {
              final product = controller.localCartProducts[index];

              return Card(
                margin: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[300],
                    child: Text(product['id'].toString()),
                  ),
                  title: Text(product['title']),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Total: \$${product['total']}"),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          // Decrement Button
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline),
                            onPressed: () {
                              controller.decrementQuantity(product['id']);
                            },
                          ),
                          Text(
                            product['quantity'].toString(),
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          // Increment Button
                          IconButton(
                            icon: Icon(Icons.add_circle_outline),
                            onPressed: () {
                              controller.incrementQuantity(product['id']);
                            },
                          ),
                        ],
                      )
                    ],
                  ),
                  trailing: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "\$${product['price']}",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    });
  }


  Widget page3(){
    return Scaffold(
      body:
      Column(
        children: [
          SizedBox(
            height: 170,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Column(
                  children: [
                    Container(
                      height: 170,
                      width: double.infinity,
                      decoration: BoxDecoration(color: Colors.lightBlueAccent),
                    ),
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(color: Colors.white),
                      ),
                    ),
                  ],
                ),
                Positioned(top: 120,
                  child:
                  InkWell(
                    onTap: (){
                      showModalBottomSheet(context: context, builder: (context)=>Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(14.0),

                          ),
                        ],

                      ));

                    },
                    child:
                    Container(
                      height: 95,
                      width: 97,
                      decoration: BoxDecoration(color: Colors.indigo,
                        image: DecorationImage(image: AssetImage("assets/images/img_2.png",),fit: BoxFit.fill),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),),

              ],
            ),
          ),
          SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Text("Name", style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold),),
              ],
            ),
          ),
          TextFormField(
            decoration: InputDecoration(
                hintText: "Enter Name",
                border: OutlineInputBorder(
                  borderSide: BorderSide(
                      color: Colors.black
                  ),
                ),
                suffixIcon: IconButton(
                    onPressed: (){
                      Get.changeTheme(Get.isDarkMode? ThemeData.light(): ThemeData.dark());
                    },
                    icon: Icon(Icons.dark_mode)),
                errorBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.black),
                )
            ),

          ),

          SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Text("Contact", style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold),),
              ],
            ),
          ),
          TextFormField(
            decoration: InputDecoration(
                hintText: "Enter Contact..",
                border: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Colors.black
                    )
                ),
                errorBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.black),
                )
            ),
          ),
          SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Text("Email", style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold),),
              ],
            ),
          ),
          TextFormField(
            decoration: InputDecoration(
                hintText: "Enter Email....",
                border: OutlineInputBorder(
                    borderSide: BorderSide(
                        color: Colors.black
                    )
                ),
                errorBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Colors.black),
                )
            ),

          ),
        ],
      ),
      // Center(
      //   child: Column(mainAxisAlignment: MainAxisAlignment.center,
      //     children: [
      //       Container(
      //         height: 95,
      //         decoration: BoxDecoration(color: Colors.indigo,
      //           image: DecorationImage(image: AssetImage("assets/images/img.png",),),
      //           shape: BoxShape.circle,
      //         ),
      //       ),SizedBox(height: 10,),
      //       Text("Harshit",style: TextStyle(fontSize: 20,fontWeight: FontWeight.bold),),
      //       SizedBox(height: 20),
      //       Padding(
      //         padding: const EdgeInsets.all(8.0),
      //         child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
      //           children: [
      //             Text("Phone number",style: TextStyle(fontSize: 17,fontWeight: FontWeight.w500),),
      //             Text("+9458765467",style: TextStyle(fontSize: 20,fontWeight: FontWeight.w700),)
      //           ],
      //         ),
      //       )
      //     ],
      //   ),
      // ),

    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(8.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.75,
      ),
      itemCount: 9,
      itemBuilder: (_, __) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[400]!,
          highlightColor: Colors.grey[200]!,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }
  Widget _buildShimmerList() {
    return ListView.builder(
      itemCount: 7,
      itemBuilder: (_, __) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[500]!,
          highlightColor: Colors.grey[200]!,
          child: ListTile(
            leading: Container(
              height: 260,
              width: 100,

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            title: Container(
              height: 16,
              width: double.infinity,
              color: Colors.white,
            ),
            subtitle: Container(
              margin: EdgeInsets.only(top: 3),
              height: 14,
              width: 150,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }

}