# R8 rules for the release build. Flutter adds its own. The text-recognition plugin names the optional
# Chinese, Devanagari, Japanese and Korean script packs, which this app does not bundle (only the Latin model
# is used), so R8 would stop on the missing classes. Nothing is kept or changed beyond ignoring them.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
