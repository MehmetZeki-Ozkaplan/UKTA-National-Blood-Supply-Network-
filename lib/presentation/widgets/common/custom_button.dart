import 'package:flutter/material.dart';
import 'package:sifa_donor/core/constants/app_colors.dart';
import 'package:sifa_donor/core/constants/app_dimens.dart';

/// Custom button widget with loading state and icon support
/// Can be used as elevated or outlined button
class CustomButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;
  final bool isLoading;
  final bool isOutlined;
  final double? height;
  final double? width;
  final EdgeInsetsGeometry? padding;

  const CustomButton({
    Key? key,
    required this.text,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.isLoading = false,
    this.isOutlined = false,
    this.height,
    this.width,
    this.padding,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ?? 
        (isOutlined ? Colors.transparent : AppColors.primary);
    final effectiveForegroundColor = foregroundColor ?? 
        (isOutlined ? AppColors.primary : AppColors.white);

    final child = isLoading
        ? SizedBox(
            width: AppDimens.iconM,
            height: AppDimens.iconM,
            child: CircularProgressIndicator(
              color: effectiveForegroundColor,
              strokeWidth: 2,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: AppDimens.iconM),
                const SizedBox(width: AppDimens.paddingS),
              ],
              Text(text),
            ],
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDimens.radiusL),
    );

    final buttonStyle = isOutlined
        ? OutlinedButton.styleFrom(
            foregroundColor: effectiveForegroundColor,
            side: BorderSide(
              color: backgroundColor ?? AppColors.primary,
              width: 2,
            ),
            shape: shape,
            padding: padding ??
                const EdgeInsets.symmetric(
                  horizontal: AppDimens.paddingL,
                  vertical: AppDimens.paddingM,
                ),
          )
        : ElevatedButton.styleFrom(
            backgroundColor: effectiveBackgroundColor,
            foregroundColor: effectiveForegroundColor,
            elevation: 4,
            shape: shape,
            padding: padding ??
                const EdgeInsets.symmetric(
                  horizontal: AppDimens.paddingL,
                  vertical: AppDimens.paddingM,
                ),
          );

    final button = isOutlined
        ? OutlinedButton(
            onPressed: isLoading ? null : onPressed,
            style: buttonStyle,
            child: child,
          )
        : ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: buttonStyle,
            child: child,
          );

    return SizedBox(
      height: height ?? AppDimens.buttonHeightL,
      width: width,
      child: button,
    );
  }
}

/// Small custom button variant
class CustomButtonSmall extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconData? icon;
  final bool isLoading;

  const CustomButtonSmall({
    Key? key,
    required this.text,
    this.onPressed,
    this.backgroundColor,
    this.foregroundColor,
    this.icon,
    this.isLoading = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CustomButton(
      text: text,
      onPressed: onPressed,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      icon: icon,
      isLoading: isLoading,
      height: AppDimens.buttonHeightM,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.paddingM,
        vertical: AppDimens.paddingS,
      ),
    );
  }
}
