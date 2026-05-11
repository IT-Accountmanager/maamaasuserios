// // import 'package:flutter/material.dart';
// // import 'package:maamaas/Services/scaffoldmessenger/messenger.dart';
// //
// // import '../../../Services/Auth_service/food_authservice.dart';
// //
// // class FavoriteButton extends StatefulWidget {
// //   // ignore: prefer_typing_uninitialized_variables
// //   final dish;
// //
// //   const FavoriteButton({required this.dish, Key? key}) : super(key: key);
// //
// //   @override
// //   // ignore: library_private_types_in_public_api
// //   _FavoriteButtonState createState() => _FavoriteButtonState();
// // }
// //
// // class _FavoriteButtonState extends State<FavoriteButton> {
// //   bool isFavorite = false;
// //
// //   Future<void> _handleFavorite() async {
// //     bool success = await food_Authservice.addToFavorites(widget.dish.dishId ?? 0);
// //     if (success) {
// //       setState(() => isFavorite = true);
// //       AppAlert.success(context, 'Added to favorites');
// //     } else {
// //       AppAlert.error(context, 'Failed to add to favorites');
// //     }
// //   }
// //
// //   @override
// //   Widget build(BuildContext context) {
// //     return IconButton(
// //       padding: EdgeInsets.zero, // remove default padding
// //       constraints: const BoxConstraints(), // shrink wrap the icon
// //       icon: Icon(
// //         isFavorite ? Icons.favorite : Icons.favorite_border,
// //         color: isFavorite ? Colors.red : Colors.grey,
// //         size: 20, // adjust size to fit CircleAvatar
// //       ),
// //       onPressed: _handleFavorite,
// //     );
// //   }
// // }
//
// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import '../../../Models/food/dish.dart';
// import '../../../Services/Auth_service/food_authservice.dart';
// import '../../../Services/scaffoldmessenger/messenger.dart';
//
// class FavoriteButton extends StatefulWidget {
//   final Dish dish;
//
//   const FavoriteButton({required this.dish, Key? key}) : super(key: key);
//
//   @override
//   State<FavoriteButton> createState() => _FavoriteButtonState();
// }
//
// class _FavoriteButtonState extends State<FavoriteButton> {
//   late bool isFavorite;
//   bool _loading = false;
//
//   @override
//   void initState() {
//     super.initState();
//     isFavorite = widget.dish.favorite ?? false; // 🔥 from API
//   }
//
//   Future<void> _handleFavorite() async {
//     if (_loading) return;
//
//     setState(() => _loading = true);
//
//     final newValue = !isFavorite;
//
//     final success = await food_Authservice.updateFavorite(
//       widget.dish.dishId ?? 0,
//       newValue,
//     );
//
//     if (!mounted) return;
//
//     if (success) {
//       setState(() => isFavorite = newValue);
//     } else {
//       AppAlert.error(context, 'Failed to update favorite');
//     }
//
//     setState(() => _loading = false);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onTap: _handleFavorite,
//       child: _loading
//           ? SizedBox(
//               width: 18,
//               height: 18,
//               child: CircularProgressIndicator(strokeWidth: 2),
//             )
//           : Icon(
//               isFavorite ? Icons.favorite : Icons.favorite_border,
//               color: isFavorite ? Colors.red : Colors.grey,
//               size: 20,
//             ),
//     );
//   }
// }

import 'package:flutter/material.dart';
import 'package:maamaas/Services/scaffoldmessenger/messenger.dart';

import '../../../Services/Auth_service/food_authservice.dart';

class FavoriteButton extends StatefulWidget {
  // ignore: prefer_typing_uninitialized_variables
  final dish;

  const FavoriteButton({required this.dish, Key? key}) : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _FavoriteButtonState createState() => _FavoriteButtonState();
}

class _FavoriteButtonState extends State<FavoriteButton> {
  bool isFavorite = false;

  Future<void> _handleFavorite() async {
    bool success = await food_Authservice.addToFavorites(widget.dish.dishId ?? 0);
    if (success) {
      setState(() => isFavorite = true);
      AppAlert.success(context, 'Added to favorites');
    } else {
      AppAlert.error(context, 'Failed to add to favorites');
    }
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      padding: EdgeInsets.zero, // remove default padding
      constraints: const BoxConstraints(), // shrink wrap the icon
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite ? Colors.red : Colors.grey,
        size: 20, // adjust size to fit CircleAvatar
      ),
      onPressed: _handleFavorite,
    );
  }
}

