# দারুল ইফতা (Darul Ifta) — Android অ্যাপ

ফতোয়া লিখে A4 PDF ও Word (.docx) বানানোর অ্যাপ। ইমেইল লগইন ও ক্লাউডে সেভ সহ।
Flutter দিয়ে তৈরি; APK বিল্ড হয় GitHub Actions-এ, তাই আপনার কম্পিউটারে কিছু ইনস্টল করা লাগবে না।

> এই কোড এখনো বিল্ড করে পরীক্ষা করা হয়নি। প্রথমবার বিল্ডে কোনো এরর এলে Actions-এর লগ কপি করে আমাকে পাঠান, ঠিক করে দেব।

---

## ধাপ ১: ফন্ট ফাইল বসান (বাধ্যতামূলক)

`assets/fonts/` ফোল্ডারে ঠিক এই দুই নামে ফাইল দিন:

| ফাইলের নাম | কোথায় পাবেন |
|---|---|
| `Kalpurush.ttf` | ইন্টারনেট থেকে "Kalpurush font download" (ফ্রি বাংলা ফন্ট) |
| `TraditionalArabic.ttf` | Windows কম্পিউটারের `C:\Windows\Fonts\trado.ttf` কপি করে নাম বদলান |

ফন্ট না থাকলে GitHub Actions শুরুতেই থেমে বলে দেবে কোনটি নেই।
Traditional Arabic মাইক্রোসফটের ফন্ট, এর লাইসেন্স শর্ত আপনার দেখে নেওয়া উচিত। ফ্রি বিকল্প চাইলে Amiri ফন্টের `.ttf` কে `TraditionalArabic.ttf` নামে দিলেও চলবে (তবে Word ফাইলে ফন্টের নাম "Traditional Arabic" ধরা থাকে)।

## ধাপ ২: Firebase সেটআপ (লগইন ও ক্লাউড সেভের জন্য)

1. https://console.firebase.google.com এ নতুন প্রজেক্ট খুলুন।
2. **Build → Authentication → Sign-in method** এ **Email/Password** চালু করুন।
3. **Build → Firestore Database → Create database** (Production mode)। তারপর **Rules** ট্যাবে এই রিপোজিটরির `firestore.rules` ফাইলের লেখা বসিয়ে Publish করুন।
4. **Project settings → Your apps → Android আইকন** চেপে অ্যাপ যোগ করুন। Package name দিন: `com.darulifta.darul_ifta` (বাকি ঘর ফাঁকা রাখা যায়)।
5. সেখান থেকে `google-services.json` ডাউনলোড করুন। ফাইলটি টেক্সট এডিটরে খুলে চারটি মান `lib/firebase_options.dart` এ বসান:

| `firebase_options.dart` | `google-services.json` এ যেখানে আছে |
|---|---|
| `apiKey` | `api_key` → `current_key` |
| `appId` | `client` → `client_info` → `mobilesdk_app_id` |
| `messagingSenderId` | `project_info` → `project_number` |
| `projectId` | `project_info` → `project_id` |

`storageBucket` এ `project_info → storage_bucket` এর মান বসান।

## ধাপ ৩: GitHub এ আপলোড ও APK বানান

1. GitHub এ নতুন repository খুলুন।
2. এই প্রজেক্টের সব ফাইল আপলোড করুন (`Add file → Upload files`)।
   `.github` ফোল্ডার (লুকানো ফোল্ডার) অনেক সময় ড্র্যাগ করলে আসে না। না এলে `Add file → Create new file` চেপে নাম দিন `.github/workflows/build-apk.yml` এবং এই প্রজেক্টের একই নামের ফাইলের লেখা পেস্ট করুন।
3. **Actions** ট্যাবে `Build APK` চালু হবে (না হলে সেখান থেকে **Run workflow** চাপুন)। প্রায় ৫-১০ মিনিট লাগে।
4. শেষ হলে ওই রানের নিচে **Artifacts → darul-ifta-apk** ডাউনলোড করুন। zip খুললে `app-release.apk` পাবেন। ফোনে ইনস্টল করুন।

---

## অ্যাপের কাঠামো

- `lib/screens/` — হোম, লগইন, প্রোফাইল, ফতোয়া ফর্ম, সংরক্ষিত তালিকা, ডেভেলপার পরিচিতি
- `lib/export/doc_model.dart` — ফতোয়ার বিন্যাস (হেডার, ঠিকানা, দলীল, মুফতীর অংশ)। PDF ও Word দুটোই এখান থেকে তৈরি হয়, তাই লেআউট একই থাকে।
- `lib/export/pdf_export.dart` — A4 PDF, ১ম পেজে হেডার, প্রতি পেজের নিচে পেজ নম্বর
- `lib/export/docx_export.dart` — A4 Word ফাইল, দুই ফন্ট ফাইলের ভেতরে এম্বেড করা
- `lib/app_state.dart`, `lib/services/cloud.dart` — লগইন, প্রোফাইল, Firestore সেভ

## জেনে রাখুন

- **PDF-এ লেখা সিলেক্ট/কপি করা যায় না।** বাংলা যুক্তাক্ষর ও আরবি ঠিকমতো দেখানোর জন্য প্রতিটি পেজ ছবি হিসেবে বসানো হয়। প্রিন্ট ও শেয়ারে কোনো সমস্যা নেই। কপি-যোগ্য লেখা লাগলে Word ফাইল ব্যবহার করুন।
- ইন্টারনেট না থাকলে "ফতোয়া সেভ করুন" চাপলে লেখা ফোনে জমা থাকে এবং অনলাইনে এলে নিজে থেকে আপলোড হয়। ফর্মের খসড়াও ফোনে অটো-সেভ হয়।
- মাদরাসার নাম খালি রাখলে ডিফল্ট তিন ভাষার হেডার ও ডিফল্ট ঠিকানা ব্যবহার হয়।
- ফর্মে "ফতোয়া নং" এর একটি ঘর যোগ করা হয়েছে, কারণ ডকুমেন্টের ওপরে ফতোয়া নং দেখানো হয়।
- আরবি সালামের লেখা `السلام عليكم ورحمة الله` (শেষে ة) দেওয়া আছে। অন্যরকম চাইলে `lib/export/doc_model.dart` এ বদলে নিন।
