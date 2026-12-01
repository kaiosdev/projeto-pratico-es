# Regras do R8/ProGuard para o build de release (flutter build apk --release).
#
# O plugin spotify_sdk (Spotify App Remote) referencia classes que não vêm no
# aplicativo (jackson e anotações do Spotify). Sem estas regras o R8 aborta com
# "Missing classes detected while running R8" e o APK não é gerado.
-dontwarn com.fasterxml.jackson.**
-dontwarn com.spotify.base.annotations.**

# O App Remote converte mensagens em JSON por reflexão: não renomear nem remover.
-keep class com.spotify.** { *; }
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
