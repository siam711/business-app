"""CI-তে তৈরি android/app/build.gradle.kts-এ রিলিজ সাইনিং বসায়।"""
p = 'android/app/build.gradle.kts'
s = open(p).read()
block = """    signingConfigs {
        create("release") {
            val props = Properties()
            props.load(FileInputStream(rootProject.file("key.properties")))
            keyAlias = props.getProperty("keyAlias")
            keyPassword = props.getProperty("keyPassword")
            storeFile = file(props.getProperty("storeFile"))
            storePassword = props.getProperty("storePassword")
        }
    }
    buildTypes {"""
assert 'buildTypes {' in s, 'buildTypes পাওয়া যায়নি'
s = s.replace('buildTypes {', block, 1)
assert 'signingConfigs.getByName("debug")' in s, 'debug signingConfig পাওয়া যায়নি'
s = s.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("release")')
s = 'import java.io.FileInputStream\nimport java.util.Properties\n' + s
open(p, 'w').write(s)
