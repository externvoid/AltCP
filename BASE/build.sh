#  Created by Tanaka Hiroshi on 2024/10/11.
P="/Users/tanaka/Documents/SwiftUI_app/CP"
cd $P
# cd ~/Documents/SwiftUI_app/MAIN
time xcodebuild -target AltCP -configuration Release -scheme AltCP archive -archivePath ./build
# \
# ARCHS=arm64 EXCLUDED_ARCHS=x86_64
afplay /System/Library/Sounds/Ping.aiff
