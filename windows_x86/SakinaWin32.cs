using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Net;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace SakinaAdhanWin32
{
    internal static class AppMeta
    {
        public const string CurrentVersion = "2.0.0";
        public const string GithubOwner = "Gohstkool";
        public const string GithubRepo = "sakina_adhan";
    }

    internal enum PrayerId { Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha }
    internal enum CalcMethod { Egyptian, UmmAlQura, MWL, Karachi, ISNA, Kuwait, Qatar }
    internal enum Madhhab { Shafii, Hanafi }

    internal class CityInfo
    {
        public string Id;
        public string NameAr;
        public string CountryAr;
        public double Lat;
        public double Lon;
        public double Tz;
        public CalcMethod DefaultMethod;

        public CityInfo(string id, string nameAr, string countryAr, double lat, double lon, double tz, CalcMethod method)
        {
            Id = id; NameAr = nameAr; CountryAr = countryAr;
            Lat = lat; Lon = lon; Tz = tz; DefaultMethod = method;
        }

        public override string ToString() { return NameAr + "، " + CountryAr; }
    }

    public class AudioTrackData
    {
        public string Id { get; set; }
        public string TitleAr { get; set; }
        public string SubtitleAr { get; set; }
        public string Category { get; set; } // "adhan", "prayer", "dhikr"
        public string DownloadUrl { get; set; }
        public string LocalPath { get; set; }
        public bool IsBuiltIn { get; set; }
        public bool IsUserCustom { get; set; }
        public string ToneKey { get; set; }

        public override string ToString() { return TitleAr ?? ""; }
    }

    public class PrayerAdhanEntry
    {
        public string PrayerKey { get; set; }
        public bool Enabled { get; set; }
        public string AudioId { get; set; }
        public int Volume { get; set; }
        public bool PreAdhanEnabled { get; set; }
        public int PreAdhanMinutes { get; set; }
        public string PreAdhanAudioId { get; set; }
    }

    public class PrayerTimeDhikrEntry
    {
        public string Id { get; set; }
        public string TitleAr { get; set; }
        public string DhikrText { get; set; }
        public string AudioId { get; set; }
        public bool BeforeAdhan { get; set; }
        public int OffsetMinutes { get; set; }
        public List<string> Prayers { get; set; }
        public bool Enabled { get; set; }

        public string ScheduleText()
        {
            string rel = BeforeAdhan ? "قبل الأذان" : "بعد الأذان";
            string pText = (Prayers == null || Prayers.Count >= 5) ? "كل الصلوات" : string.Join("، ", Prayers.ToArray());
            return string.Format("{0} بـ {1} د • {2}", rel, OffsetMinutes, pText);
        }
    }

    public class DhikrAlarmEntry
    {
        public string Id { get; set; }
        public string TitleAr { get; set; }
        public string DhikrText { get; set; }
        public string AudioId { get; set; }
        public bool IsFixedTime { get; set; }
        public int IntervalMinutes { get; set; }
        public int StartHour { get; set; }
        public int EndHour { get; set; }
        public int FixedHour { get; set; }
        public int FixedMinute { get; set; }
        public bool FridayOnly { get; set; }
        public bool Enabled { get; set; }

        public string ScheduleText()
        {
            string day = FridayOnly ? "الجمعة فقط" : "يومياً";
            if (IsFixedTime)
            {
                bool pm = FixedHour >= 12;
                int h12 = FixedHour % 12;
                if (h12 == 0) h12 = 12;
                return string.Format("الساعة {0:00}:{1:00} {2} • {3}", h12, FixedMinute, pm ? "م" : "ص", day);
            }
            return string.Format("كل {0} دقيقة ({1}:00 إلى {2}:00) • {3}", IntervalMinutes, StartHour, EndHour, day);
        }
    }

    public class UserSettings
    {
        public string CityId { get; set; }
        public int MethodIndex { get; set; }
        public int MadhhabIndex { get; set; }
        public bool FloatingEnabled { get; set; }
        public double FloatingOpacity { get; set; }
        public bool Muted { get; set; }
        public List<PrayerAdhanEntry> AdhanConfigs { get; set; }
        public List<PrayerTimeDhikrEntry> PrayerDhikrReminders { get; set; }
        public List<DhikrAlarmEntry> DhikrAlarms { get; set; }
        public List<AudioTrackData> CustomTracks { get; set; }
        public Dictionary<string, string> DownloadedPaths { get; set; }

        public static UserSettings CreateDefaults()
        {
            UserSettings s = new UserSettings();
            s.CityId = "cairo";
            s.MethodIndex = (int)CalcMethod.Egyptian;
            s.MadhhabIndex = (int)Madhhab.Shafii;
            s.FloatingEnabled = true;
            s.FloatingOpacity = 0.94;
            s.Muted = false;
            s.AdhanConfigs = new List<PrayerAdhanEntry>
            {
                new PrayerAdhanEntry { PrayerKey = "الفجر", Enabled = true, AudioId = "adhan_fajr", Volume = 100, PreAdhanEnabled = true, PreAdhanMinutes = 10, PreAdhanAudioId = "prayer_prepare_reminder" },
                new PrayerAdhanEntry { PrayerKey = "الظهر", Enabled = true, AudioId = "adhan_makkah", Volume = 100, PreAdhanEnabled = true, PreAdhanMinutes = 10, PreAdhanAudioId = "prayer_prepare_reminder" },
                new PrayerAdhanEntry { PrayerKey = "العصر", Enabled = true, AudioId = "adhan_makkah", Volume = 100, PreAdhanEnabled = true, PreAdhanMinutes = 10, PreAdhanAudioId = "prayer_prepare_reminder" },
                new PrayerAdhanEntry { PrayerKey = "المغرب", Enabled = true, AudioId = "adhan_madinah", Volume = 100, PreAdhanEnabled = true, PreAdhanMinutes = 10, PreAdhanAudioId = "prayer_prepare_reminder" },
                new PrayerAdhanEntry { PrayerKey = "العشاء", Enabled = true, AudioId = "adhan_afasy", Volume = 100, PreAdhanEnabled = false, PreAdhanMinutes = 10, PreAdhanAudioId = "prayer_prepare_reminder" }
            };
            s.PrayerDhikrReminders = new List<PrayerTimeDhikrEntry>
            {
                new PrayerTimeDhikrEntry { Id = "ptr_1", TitleAr = "دعاء ما بعد الأذان", DhikrText = "اللهم رب هذه الدعوة التامة والصلاة القائمة آت محمداً الوسيلة والفضيلة...", AudioId = "prayer_after_adhan_dua", BeforeAdhan = false, OffsetMinutes = 3, Prayers = new List<string> { "الفجر", "الظهر", "العصر", "المغرب", "العشاء" }, Enabled = true },
                new PrayerTimeDhikrEntry { Id = "ptr_2", TitleAr = "أذكار ما بعد الصلاة", DhikrText = "أستغفر الله (ثلاثاً)، اللهم أنت السلام ومنك السلام تباركت يا ذا الجلال والإكرام", AudioId = "prayer_post_salah_adhkar", BeforeAdhan = false, OffsetMinutes = 15, Prayers = new List<string> { "الفجر", "الظهر", "العصر", "المغرب", "العشاء" }, Enabled = true }
            };
            s.DhikrAlarms = new List<DhikrAlarmEntry>
            {
                new DhikrAlarmEntry { Id = "da_1", TitleAr = "الصلاة على النبي ﷺ", DhikrText = "اللهم صلِّ وسلِّم وبارك على نبينا محمد ﷺ", AudioId = "dhikr_salawat", IsFixedTime = false, IntervalMinutes = 30, StartHour = 8, EndHour = 23, FixedHour = 8, FixedMinute = 0, FridayOnly = false, Enabled = true },
                new DhikrAlarmEntry { Id = "da_2", TitleAr = "الاستغفار المتكرر", DhikrText = "أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه", AudioId = "dhikr_istighfar", IsFixedTime = false, IntervalMinutes = 60, StartHour = 9, EndHour = 22, FixedHour = 9, FixedMinute = 0, FridayOnly = false, Enabled = true },
                new DhikrAlarmEntry { Id = "da_3", TitleAr = "منبه أذكار الصباح", DhikrText = "أصبحنا وأصبح الملك لله — وقت أذكار الصباح", AudioId = "dhikr_morning_audio", IsFixedTime = true, IntervalMinutes = 60, StartHour = 6, EndHour = 22, FixedHour = 6, FixedMinute = 30, FridayOnly = false, Enabled = true },
                new DhikrAlarmEntry { Id = "da_4", TitleAr = "منبه أذكار المساء", DhikrText = "أمسينا وأمسى الملك لله — وقت أذكار المساء", AudioId = "dhikr_evening_audio", IsFixedTime = true, IntervalMinutes = 60, StartHour = 6, EndHour = 22, FixedHour = 16, FixedMinute = 30, FridayOnly = false, Enabled = true },
                new DhikrAlarmEntry { Id = "da_5", TitleAr = "تذكير يوم الجمعة والكهف", DhikrText = "أكثروا من الصلاة على النبي ﷺ وقراءة سورة الكهف", AudioId = "dhikr_salawat", IsFixedTime = true, IntervalMinutes = 60, StartHour = 8, EndHour = 22, FixedHour = 13, FixedMinute = 0, FridayOnly = true, Enabled = true }
            };
            s.CustomTracks = new List<AudioTrackData>();
            s.DownloadedPaths = new Dictionary<string, string>();
            return s;
        }

        private static string DataDir()
        {
            string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "SakinaAdhan");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            return dir;
        }

        public static string AudioDir()
        {
            string dir = Path.Combine(DataDir(), "audio");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            return dir;
        }

        public static UserSettings Load()
        {
            UserSettings def = CreateDefaults();
            try
            {
                string p = Path.Combine(DataDir(), "settings_v2.json");
                if (!File.Exists(p)) return def;
                string json = File.ReadAllText(p, Encoding.UTF8);
                JavaScriptSerializer ser = new JavaScriptSerializer();
                UserSettings loaded = ser.Deserialize<UserSettings>(json);
                if (loaded == null) return def;
                if (string.IsNullOrEmpty(loaded.CityId)) loaded.CityId = def.CityId;
                if (loaded.FloatingOpacity < 0.4 || loaded.FloatingOpacity > 1.0) loaded.FloatingOpacity = 0.94;
                if (loaded.AdhanConfigs == null || loaded.AdhanConfigs.Count < 5) loaded.AdhanConfigs = def.AdhanConfigs;
                if (loaded.PrayerDhikrReminders == null) loaded.PrayerDhikrReminders = def.PrayerDhikrReminders;
                if (loaded.DhikrAlarms == null) loaded.DhikrAlarms = def.DhikrAlarms;
                if (loaded.CustomTracks == null) loaded.CustomTracks = new List<AudioTrackData>();
                if (loaded.DownloadedPaths == null) loaded.DownloadedPaths = new Dictionary<string, string>();
                return loaded;
            }
            catch { return def; }
        }

        public void Save()
        {
            try
            {
                string p = Path.Combine(DataDir(), "settings_v2.json");
                JavaScriptSerializer ser = new JavaScriptSerializer();
                File.WriteAllText(p, ser.Serialize(this), Encoding.UTF8);
            }
            catch { }
        }
    }

    internal static class WinAudioEngine
    {
        [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
        private static extern int mciSendStringW(string command, StringBuilder buffer, int bufferSize, IntPtr hwndCallback);

        private const string Alias = "sakina_audio";

        public static void Stop()
        {
            try
            {
                mciSendStringW("stop " + Alias, null, 0, IntPtr.Zero);
                mciSendStringW("close " + Alias, null, 0, IntPtr.Zero);
            }
            catch { }
        }

        public static void PlayTrack(AudioTrackData track, int volumePercent)
        {
            Stop();
            if (track == null) return;
            string path = (!string.IsNullOrEmpty(track.LocalPath) && File.Exists(track.LocalPath))
                ? track.LocalPath
                : EnsureBuiltInWav(track.ToneKey ?? "gentle");

            try
            {
                int vol = Math.Max(50, Math.Min(1000, volumePercent * 10));
                mciSendStringW("open \"" + path + "\" alias " + Alias, null, 0, IntPtr.Zero);
                mciSendStringW("setaudio " + Alias + " volume to " + vol, null, 0, IntPtr.Zero);
                mciSendStringW("play " + Alias, null, 0, IntPtr.Zero);
            }
            catch { }
        }

        public static string DownloadTrack(AudioTrackData track)
        {
            if (track == null || string.IsNullOrEmpty(track.DownloadUrl)) return null;
            try
            {
                ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072;
                string outFile = Path.Combine(UserSettings.AudioDir(), track.Id + ".mp3");
                using (WebClient wc = new WebClient())
                {
                    wc.Headers.Add("User-Agent", "SakinaAdhanWin32/" + AppMeta.CurrentVersion);
                    wc.DownloadFile(track.DownloadUrl, outFile);
                }
                FileInfo fi = new FileInfo(outFile);
                if (fi.Exists && fi.Length > 512) return outFile;
            }
            catch { }
            return null;
        }

        private static string EnsureBuiltInWav(string toneKey)
        {
            string file = Path.Combine(UserSettings.AudioDir(), "builtin_" + toneKey + ".wav");
            if (File.Exists(file) && new FileInfo(file).Length > 1000) return file;

            int sr = 22050;
            double[] freqs;
            double[] durs;
            if (toneKey == "adhan_chime")
            {
                freqs = new double[] { 440.0, 554.37, 659.25, 880.0 };
                durs = new double[] { 0.45, 0.45, 0.55, 0.85 };
            }
            else if (toneKey == "prayer_dhikr")
            {
                freqs = new double[] { 523.25, 659.25, 783.99 };
                durs = new double[] { 0.35, 0.40, 0.70 };
            }
            else
            {
                freqs = new double[] { 587.33, 783.99 };
                durs = new double[] { 0.30, 0.55 };
            }

            using (MemoryStream pcm = new MemoryStream())
            {
                for (int n = 0; n < freqs.Length; n++)
                {
                    int samples = (int)(sr * durs[n]);
                    for (int i = 0; i < samples; i++)
                    {
                        double t = (double)i / sr;
                        double attack = Math.Min(1.0, t / 0.02);
                        double decay = Math.Exp(-3.2 * t);
                        double w = (0.72 * Math.Sin(2.0 * Math.PI * freqs[n] * t) +
                                    0.28 * Math.Sin(4.0 * Math.PI * freqs[n] * t)) * attack * decay;
                        short s = (short)Math.Max(-32767, Math.Min(32767, (int)(w * 24000.0)));
                        pcm.WriteByte((byte)(s & 0xFF));
                        pcm.WriteByte((byte)((s >> 8) & 0xFF));
                    }
                }
                byte[] data = pcm.ToArray();
                using (FileStream fs = new FileStream(file, FileMode.Create, FileAccess.Write))
                using (BinaryWriter bw = new BinaryWriter(fs))
                {
                    bw.Write(Encoding.ASCII.GetBytes("RIFF"));
                    bw.Write(data.Length + 36);
                    bw.Write(Encoding.ASCII.GetBytes("WAVE"));
                    bw.Write(Encoding.ASCII.GetBytes("fmt "));
                    bw.Write(16);
                    bw.Write((short)1);
                    bw.Write((short)1);
                    bw.Write(sr);
                    bw.Write(sr * 2);
                    bw.Write((short)2);
                    bw.Write((short)16);
                    bw.Write(Encoding.ASCII.GetBytes("data"));
                    bw.Write(data.Length);
                    bw.Write(data);
                }
            }
            return file;
        }
    }

    internal static class Catalog
    {
        public static readonly List<CityInfo> Cities = new List<CityInfo>
        {
            new CityInfo("cairo", "القاهرة", "مصر", 30.0444, 31.2357, 2.0, CalcMethod.Egyptian),
            new CityInfo("alexandria", "الإسكندرية", "مصر", 31.2001, 29.9187, 2.0, CalcMethod.Egyptian),
            new CityInfo("makkah", "مكة المكرمة", "السعودية", 21.4225, 39.8262, 3.0, CalcMethod.UmmAlQura),
            new CityInfo("madinah", "المدينة المنورة", "السعودية", 24.4672, 39.6111, 3.0, CalcMethod.UmmAlQura),
            new CityInfo("riyadh", "الرياض", "السعودية", 24.7136, 46.6753, 3.0, CalcMethod.UmmAlQura),
            new CityInfo("dubai", "دبي", "الإمارات", 25.2048, 55.2708, 4.0, CalcMethod.UmmAlQura),
            new CityInfo("kuwait", "الكويت", "الكويت", 29.3759, 47.9774, 3.0, CalcMethod.Kuwait),
            new CityInfo("doha", "الدوحة", "قطر", 25.2854, 51.5310, 3.0, CalcMethod.Qatar),
            new CityInfo("amman", "عمّان", "الأردن", 31.9454, 35.9284, 3.0, CalcMethod.MWL),
            new CityInfo("jerusalem", "القدس", "فلسطين", 31.7683, 35.2137, 2.0, CalcMethod.Egyptian),
            new CityInfo("baghdad", "بغداد", "العراق", 33.3152, 44.3661, 3.0, CalcMethod.MWL),
            new CityInfo("casablanca", "الدار البيضاء", "المغرب", 33.5731, -7.5898, 1.0, CalcMethod.MWL),
            new CityInfo("algiers", "الجزائر", "الجزائر", 36.7538, 3.0588, 1.0, CalcMethod.MWL),
            new CityInfo("tunis", "تونس", "تونس", 36.8065, 10.1815, 1.0, CalcMethod.MWL),
            new CityInfo("istanbul", "إسطنبول", "تركيا", 41.0082, 28.9784, 3.0, CalcMethod.MWL),
            new CityInfo("london", "لندن", "المملكة المتحدة", 51.5072, -0.1276, 0.0, CalcMethod.MWL)
        };

        public static List<AudioTrackData> DefaultLibrary()
        {
            return new List<AudioTrackData>
            {
                new AudioTrackData { Id = "adhan_makkah", TitleAr = "أذان الحرم المكي", SubtitleAr = "الشيخ علي ملا • قابل للتحميل أوفلاين", Category = "adhan", DownloadUrl = "https://cdn.aladhan.com/audio/adhans/a1.mp3", ToneKey = "adhan_chime" },
                new AudioTrackData { Id = "adhan_madinah", TitleAr = "أذان المسجد النبوي", SubtitleAr = "المدينة المنورة • قابل للتحميل أوفلاين", Category = "adhan", DownloadUrl = "https://cdn.aladhan.com/audio/adhans/a2.mp3", ToneKey = "adhan_chime" },
                new AudioTrackData { Id = "adhan_aqsa", TitleAr = "أذان المسجد الأقصى", SubtitleAr = "القدس الشريف • قابل للتحميل أوفلاين", Category = "adhan", DownloadUrl = "https://cdn.aladhan.com/audio/adhans/a3.mp3", ToneKey = "adhan_chime" },
                new AudioTrackData { Id = "adhan_afasy", TitleAr = "أذان مشاري العفاسي", SubtitleAr = "صوت خاشع • قابل للتحميل أوفلاين", Category = "adhan", DownloadUrl = "https://cdn.aladhan.com/audio/adhans/a4.mp3", ToneKey = "adhan_chime" },
                new AudioTrackData { Id = "adhan_fajr", TitleAr = "أذان الفجر الخاص", SubtitleAr = "الصلاة خير من النوم • قابل للتحميل أوفلاين", Category = "adhan", DownloadUrl = "https://cdn.aladhan.com/audio/adhans/a9.mp3", ToneKey = "adhan_chime" },
                new AudioTrackData { Id = "adhan_takbir_offline", TitleAr = "تنبيه أذان هادئ (مدمج أوفلاين)", SubtitleAr = "يعمل فوراً بدون تحميل", Category = "adhan", IsBuiltIn = true, ToneKey = "adhan_chime" },

                new AudioTrackData { Id = "prayer_after_adhan_dua", TitleAr = "دعاء ما بعد الأذان", SubtitleAr = "اللهم رب هذه الدعوة التامة...", Category = "prayer", IsBuiltIn = true, ToneKey = "prayer_dhikr" },
                new AudioTrackData { Id = "prayer_post_salah_adhkar", TitleAr = "أذكار ما بعد الصلاة المفروضة", SubtitleAr = "أستغفر الله، اللهم أنت السلام...", Category = "prayer", IsBuiltIn = true, ToneKey = "prayer_dhikr" },
                new AudioTrackData { Id = "prayer_prepare_reminder", TitleAr = "تذكير الاستعداد للوضوء والصلاة", SubtitleAr = "تنبيه لطيف قبل دخول الأذان", Category = "prayer", IsBuiltIn = true, ToneKey = "gentle" },
                new AudioTrackData { Id = "prayer_iqamah_reminder", TitleAr = "الدعاء بين الأذان والإقامة", SubtitleAr = "الدعاء لا يُرد بين الأذان والإقامة", Category = "prayer", IsBuiltIn = true, ToneKey = "prayer_dhikr" },

                new AudioTrackData { Id = "dhikr_salawat", TitleAr = "الصلاة على النبي ﷺ", SubtitleAr = "اللهم صلِّ وسلم على نبينا محمد ﷺ", Category = "dhikr", IsBuiltIn = true, ToneKey = "gentle" },
                new AudioTrackData { Id = "dhikr_istighfar", TitleAr = "الاستغفار", SubtitleAr = "أستغفر الله العظيم وأتوب إليه", Category = "dhikr", IsBuiltIn = true, ToneKey = "gentle" },
                new AudioTrackData { Id = "dhikr_tasbih", TitleAr = "سبحان الله وبحمده", SubtitleAr = "سبحان الله وبحمده، سبحان الله العظيم", Category = "dhikr", IsBuiltIn = true, ToneKey = "gentle" },
                new AudioTrackData { Id = "dhikr_morning_audio", TitleAr = "تنبيه أذكار الصباح", SubtitleAr = "أصبحنا وأصبح الملك لله", Category = "dhikr", IsBuiltIn = true, ToneKey = "prayer_dhikr" },
                new AudioTrackData { Id = "dhikr_evening_audio", TitleAr = "تنبيه أذكار المساء", SubtitleAr = "أمسينا وأمسى الملك لله", Category = "dhikr", IsBuiltIn = true, ToneKey = "prayer_dhikr" }
            };
        }

        public static CityInfo FindCity(string id)
        {
            foreach (CityInfo c in Cities) if (c.Id == id) return c;
            return Cities[0];
        }

        public static string PrayerArabicName(PrayerId id)
        {
            switch (id)
            {
                case PrayerId.Fajr: return "الفجر";
                case PrayerId.Sunrise: return "الشروق";
                case PrayerId.Dhuhr: return "الظهر";
                case PrayerId.Asr: return "العصر";
                case PrayerId.Maghrib: return "المغرب";
                case PrayerId.Isha: return "العشاء";
                default: return "الصلاة";
            }
        }

        public static string MethodArabicName(CalcMethod m)
        {
            switch (m)
            {
                case CalcMethod.Egyptian: return "الهيئة المصرية العامة للمساحة";
                case CalcMethod.UmmAlQura: return "أم القرى (مكة المكرمة)";
                case CalcMethod.MWL: return "رابطة العالم الإسلامي";
                case CalcMethod.Karachi: return "جامعة العلوم الإسلامية (كراتشي)";
                case CalcMethod.ISNA: return "الجمعية الإسلامية لأمريكا الشمالية";
                case CalcMethod.Kuwait: return "الكويت";
                case CalcMethod.Qatar: return "قطر";
                default: return "الهيئة المصرية";
            }
        }
    }

    internal class DailySchedule
    {
        public DateTime Date, Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha;
    }

    internal class NextPrayerResult
    {
        public PrayerId Prayer;
        public DateTime Time;
        public TimeSpan Remaining;
        public double Progress;
    }

    internal static class PrayerCalc
    {
        public static DailySchedule Calculate(DateTime date, CityInfo city, CalcMethod method, Madhhab madhhab)
        {
            DateTime baseDate = new DateTime(date.Year, date.Month, date.Day);
            double jd = JulianDate(baseDate.Year, baseDate.Month, baseDate.Day) - city.Lon / (15.0 * 24.0);
            double fajrAngle = 19.5, ishaAngle = 17.5;
            int ishaMin = 0;

            if (method == CalcMethod.Egyptian) { fajrAngle = 19.5; ishaAngle = 17.5; }
            else if (method == CalcMethod.UmmAlQura) { fajrAngle = 18.5; ishaMin = 90; }
            else if (method == CalcMethod.MWL) { fajrAngle = 18.0; ishaAngle = 17.0; }
            else if (method == CalcMethod.Karachi) { fajrAngle = 18.0; ishaAngle = 18.0; }
            else if (method == CalcMethod.ISNA) { fajrAngle = 15.0; ishaAngle = 15.0; }
            else if (method == CalcMethod.Kuwait) { fajrAngle = 18.0; ishaAngle = 17.5; }
            else if (method == CalcMethod.Qatar) { fajrAngle = 18.0; ishaMin = 90; }

            double tF = 5.0 / 24.0, tSr = 6.0 / 24.0, tD = 12.0 / 24.0, tA = 15.0 / 24.0, tSs = 18.0 / 24.0, tI = 19.0 / 24.0;
            double asrFactor = madhhab == Madhhab.Hanafi ? 2.0 : 1.0;

            for (int i = 0; i < 2; i++)
            {
                double fH = SunAngleTime(jd, city.Lat, fajrAngle, tF, true);
                double srH = SunAngleTime(jd, city.Lat, 0.833, tSr, true);
                double dH = MidDay(jd, tD);
                double aH = AsrTime(jd, city.Lat, asrFactor, tA);
                double ssH = SunAngleTime(jd, city.Lat, 0.833, tSs, false);
                double iH = ishaMin > 0 ? ssH + (ishaMin / 60.0) : SunAngleTime(jd, city.Lat, ishaAngle, tI, false);
                tF = fH / 24.0; tSr = srH / 24.0; tD = dH / 24.0; tA = aH / 24.0; tSs = ssH / 24.0; tI = iH / 24.0;
            }

            double tzAdj = city.Tz - city.Lon / 15.0;
            DailySchedule s = new DailySchedule();
            s.Date = baseDate;
            s.Fajr = HoursToDate(baseDate, tF * 24.0 + tzAdj);
            s.Sunrise = HoursToDate(baseDate, tSr * 24.0 + tzAdj);
            s.Dhuhr = HoursToDate(baseDate, tD * 24.0 + tzAdj);
            s.Asr = HoursToDate(baseDate, tA * 24.0 + tzAdj);
            s.Maghrib = HoursToDate(baseDate, tSs * 24.0 + tzAdj);
            s.Isha = HoursToDate(baseDate, tI * 24.0 + tzAdj);
            return s;
        }

        public static NextPrayerResult NextPrayer(DateTime now, DailySchedule today, DailySchedule tomorrow, DailySchedule yesterday)
        {
            PrayerId[] ids = new PrayerId[] { PrayerId.Fajr, PrayerId.Dhuhr, PrayerId.Asr, PrayerId.Maghrib, PrayerId.Isha };
            DateTime[] times = new DateTime[] { today.Fajr, today.Dhuhr, today.Asr, today.Maghrib, today.Isha };
            for (int i = 0; i < ids.Length; i++)
            {
                if (times[i] > now)
                {
                    DateTime prev = i == 0 ? yesterday.Isha : times[i - 1];
                    return BuildNext(ids[i], times[i], prev, now);
                }
            }
            return BuildNext(PrayerId.Fajr, tomorrow.Fajr, today.Isha, now);
        }

        private static NextPrayerResult BuildNext(PrayerId p, DateTime nextT, DateTime prevT, DateTime now)
        {
            TimeSpan rem = nextT - now;
            if (rem < TimeSpan.Zero) rem = TimeSpan.Zero;
            double total = (nextT - prevT).TotalSeconds;
            double elapsed = (now - prevT).TotalSeconds;
            NextPrayerResult r = new NextPrayerResult();
            r.Prayer = p; r.Time = nextT; r.Remaining = rem;
            r.Progress = total > 0 ? Math.Max(0.0, Math.Min(1.0, elapsed / total)) : 0.0;
            return r;
        }

        private static double JulianDate(int y, int m, int d)
        {
            if (m <= 2) { y -= 1; m += 12; }
            double a = Math.Floor(y / 100.0);
            double b = 2 - a + Math.Floor(a / 4.0);
            return Math.Floor(365.25 * (y + 4716)) + Math.Floor(30.6001 * (m + 1)) + d + b - 1524.5;
        }

        private static void SunPos(double jd, out double decl, out double eqt)
        {
            double d = jd - 2451545.0;
            double g = Fix(357.529 + 0.98560028 * d, 360.0);
            double q = Fix(280.459 + 0.98564736 * d, 360.0);
            double l = Fix(q + 1.915 * SinD(g) + 0.020 * SinD(2 * g), 360.0);
            double e = 23.439 - 0.00000036 * d;
            double ra = Atan2D(CosD(e) * SinD(l), CosD(l)) / 15.0;
            eqt = q / 15.0 - Fix(ra, 24.0);
            decl = AsinD(SinD(e) * SinD(l));
        }

        private static double MidDay(double jd, double frac)
        {
            double decl, eqt; SunPos(jd + frac, out decl, out eqt);
            return Fix(12.0 - eqt, 24.0);
        }

        private static double SunAngleTime(double jd, double lat, double angle, double frac, bool ccw)
        {
            double decl, eqt; SunPos(jd + frac, out decl, out eqt);
            double noon = MidDay(jd, frac);
            double cosH = (-SinD(angle) - SinD(decl) * SinD(lat)) / (CosD(decl) * CosD(lat));
            if (cosH > 1.0) cosH = 1.0; if (cosH < -1.0) cosH = -1.0;
            double t = AcosD(cosH) / 15.0;
            return noon + (ccw ? -t : t);
        }

        private static double AsrTime(double jd, double lat, double factor, double frac)
        {
            double decl, eqt; SunPos(jd + frac, out decl, out eqt);
            double angle = -AcotD(factor + TanD(Math.Abs(lat - decl)));
            return SunAngleTime(jd, lat, angle, frac, false);
        }

        private static DateTime HoursToDate(DateTime b, double hours)
        {
            int tot = (int)Math.Round(Fix(hours, 24.0) * 60.0);
            return new DateTime(b.Year, b.Month, b.Day, (tot / 60) % 24, tot % 60, 0);
        }

        private static double Dtr(double d) { return d * Math.PI / 180.0; }
        private static double Rtd(double r) { return r * 180.0 / Math.PI; }
        private static double SinD(double d) { return Math.Sin(Dtr(d)); }
        private static double CosD(double d) { return Math.Cos(Dtr(d)); }
        private static double TanD(double d) { return Math.Tan(Dtr(d)); }
        private static double AsinD(double x) { return Rtd(Math.Asin(x)); }
        private static double AcosD(double x) { return Rtd(Math.Acos(x)); }
        private static double Atan2D(double y, double x) { return Rtd(Math.Atan2(y, x)); }
        private static double AcotD(double x) { return Rtd(Math.Atan(1.0 / x)); }
        private static double Fix(double a, double b) { double r = a - b * Math.Floor(a / b); return r < 0 ? r + b : r; }

        public static string FormatArabicTime(DateTime dt)
        {
            bool pm = dt.Hour >= 12; int h = dt.Hour % 12; if (h == 0) h = 12;
            return string.Format("{0:00}:{1:00} {2}", h, dt.Minute, pm ? "م" : "ص");
        }

        public static string FormatCountdown(TimeSpan ts)
        {
            int t = (int)Math.Max(0, ts.TotalSeconds);
            return string.Format("{0:00}:{1:00}:{2:00}", t / 3600, (t % 3600) / 60, t % 60);
        }
    }

    internal static class GitHubUpdater
    {
        public class UpdateInfo { public bool HasUpdate; public string LatestTag, DownloadUrl, Error; }

        public static UpdateInfo Check()
        {
            UpdateInfo info = new UpdateInfo();
            try
            {
                ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072;
                string url = string.Format("https://api.github.com/repos/{0}/{1}/releases/latest", AppMeta.GithubOwner, AppMeta.GithubRepo);
                using (WebClient wc = new WebClient())
                {
                    wc.Encoding = Encoding.UTF8;
                    wc.Headers.Add("User-Agent", "SakinaAdhanWin32/" + AppMeta.CurrentVersion);
                    wc.Headers.Add("Accept", "application/vnd.github+json");
                    JavaScriptSerializer ser = new JavaScriptSerializer();
                    Dictionary<string, object> obj = ser.Deserialize<Dictionary<string, object>>(wc.DownloadString(url));
                    if (obj == null) return info;
                    string tag = obj.ContainsKey("tag_name") && obj["tag_name"] != null ? obj["tag_name"].ToString() : "";
                    string htmlUrl = obj.ContainsKey("html_url") && obj["html_url"] != null ? obj["html_url"].ToString() : "";
                    string bestAsset = htmlUrl;
                    if (obj.ContainsKey("assets") && obj["assets"] is object[])
                    {
                        foreach (object item in (object[])obj["assets"])
                        {
                            Dictionary<string, object> a = item as Dictionary<string, object>;
                            if (a == null) continue;
                            string nm = a.ContainsKey("name") && a["name"] != null ? a["name"].ToString().ToLowerInvariant() : "";
                            string dl = a.ContainsKey("browser_download_url") && a["browser_download_url"] != null ? a["browser_download_url"].ToString() : "";
                            if (nm.Contains("32bit") && nm.EndsWith(".exe")) { bestAsset = dl; break; }
                        }
                    }
                    info.LatestTag = tag;
                    info.DownloadUrl = bestAsset;
                    info.HasUpdate = IsNewer(AppMeta.CurrentVersion, tag);
                }
            }
            catch (Exception ex) { info.Error = ex.Message; }
            return info;
        }

        private static bool IsNewer(string cur, string cand)
        {
            int[] a = ParseVer(cur), b = ParseVer(cand);
            if (a == null || b == null) return false;
            int len = Math.Max(a.Length, b.Length);
            for (int i = 0; i < len; i++)
            {
                int va = i < a.Length ? a[i] : 0;
                int vb = i < b.Length ? b[i] : 0;
                if (vb != va) return vb > va;
            }
            return false;
        }

        private static int[] ParseVer(string raw)
        {
            if (string.IsNullOrEmpty(raw)) return null;
            string s = raw.Trim();
            if (s.StartsWith("v") || s.StartsWith("V")) s = s.Substring(1);
            int cut = s.IndexOfAny(new char[] { '+', '-' });
            if (cut > 0) s = s.Substring(0, cut);
            string[] parts = s.Split('.');
            int[] nums = new int[parts.Length];
            for (int i = 0; i < parts.Length; i++) { int n; if (!int.TryParse(parts[i], out n)) return null; nums[i] = n; }
            return nums;
        }
    }

    internal class FloatingClockForm : Form
    {
        private const int WM_NCLBUTTONDOWN = 0xA1;
        private const int HT_CAPTION = 0x2;
        [DllImport("user32.dll")] private static extern bool ReleaseCapture();
        [DllImport("user32.dll")] private static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);

        private readonly Label _lblPrayer;
        private readonly Label _lblTime;
        private Color _borderColor = Color.FromArgb(20, 184, 166);

        public FloatingClockForm(Action onOpenMain, Action onHide, Action onStopAudio)
        {
            FormBorderStyle = FormBorderStyle.None;
            TopMost = true;
            ShowInTaskbar = false;
            StartPosition = FormStartPosition.Manual;
            Size = new Size(168, 56);
            BackColor = Color.FromArgb(15, 23, 42);
            Opacity = 0.94;
            RightToLeft = RightToLeft.Yes;
            DoubleBuffered = true;

            Rectangle area = Screen.PrimaryScreen.WorkingArea;
            Location = new Point(area.Right - Width - 20, area.Top + 24);

            _lblPrayer = new Label();
            _lblPrayer.Text = "الصلاة القادمة";
            _lblPrayer.ForeColor = Color.FromArgb(203, 213, 225);
            _lblPrayer.Font = new Font("Segoe UI", 8.5f);
            _lblPrayer.TextAlign = ContentAlignment.MiddleCenter;
            _lblPrayer.Dock = DockStyle.Top;
            _lblPrayer.Height = 22;
            _lblPrayer.Cursor = Cursors.SizeAll;

            _lblTime = new Label();
            _lblTime.Text = "00:00:00";
            _lblTime.ForeColor = Color.White;
            _lblTime.Font = new Font("Consolas", 13f, FontStyle.Bold);
            _lblTime.TextAlign = ContentAlignment.MiddleCenter;
            _lblTime.Dock = DockStyle.Fill;
            _lblTime.Cursor = Cursors.SizeAll;

            Controls.Add(_lblTime);
            Controls.Add(_lblPrayer);

            ContextMenuStrip menu = new ContextMenuStrip();
            menu.RightToLeft = RightToLeft.Yes;
            menu.Items.Add("فتح نافذة سكينة", null, delegate { onOpenMain(); });
            menu.Items.Add("إيقاف الصوت الحالي", null, delegate { onStopAudio(); });
            menu.Items.Add("إخفاء الزر العائم", null, delegate { onHide(); });
            ContextMenuStrip = menu;

            MouseDown += HandleDrag; _lblPrayer.MouseDown += HandleDrag; _lblTime.MouseDown += HandleDrag;
            DoubleClick += delegate { onOpenMain(); }; _lblPrayer.DoubleClick += delegate { onOpenMain(); }; _lblTime.DoubleClick += delegate { onOpenMain(); };

            using (GraphicsPath path = RoundedRect(new Rectangle(0, 0, Width, Height), 26))
                Region = new Region(path);
        }

        private static GraphicsPath RoundedRect(Rectangle b, int r)
        {
            int d = r * 2;
            GraphicsPath p = new GraphicsPath();
            p.AddArc(b.X, b.Y, d, d, 180, 90);
            p.AddArc(b.Right - d, b.Y, d, d, 270, 90);
            p.AddArc(b.Right - d, b.Bottom - d, d, d, 0, 90);
            p.AddArc(b.X, b.Bottom - d, d, d, 90, 90);
            p.CloseFigure();
            return p;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            using (GraphicsPath path = RoundedRect(new Rectangle(1, 1, Width - 3, Height - 3), 25))
            using (Pen pen = new Pen(_borderColor, 2.5f))
                e.Graphics.DrawPath(pen, path);
        }

        private void HandleDrag(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left) { ReleaseCapture(); SendMessage(Handle, WM_NCLBUTTONDOWN, HT_CAPTION, 0); }
        }

        public void UpdateDisplay(string prayerName, string countdown, double opacity, bool urgent)
        {
            _lblPrayer.Text = prayerName + " بعد";
            _lblTime.Text = countdown;
            Opacity = Math.Max(0.4, Math.Min(1.0, opacity));
            Color nb = urgent ? Color.FromArgb(245, 158, 11) : Color.FromArgb(20, 184, 166);
            if (_borderColor != nb) { _borderColor = nb; Invalidate(); }
        }
    }

    internal class MainForm : Form
    {
        private UserSettings _settings;
        private DailySchedule _today, _tomorrow, _yesterday;
        private NextPrayerResult _next;

        private readonly NotifyIcon _tray;
        private readonly FloatingClockForm _floating;
        private readonly System.Windows.Forms.Timer _tickTimer;

        private Panel _updateBar;
        private Label _lblUpdateBar;
        private string _latestDownloadUrl = "";

        // Tab 1: Prayers & Separate Adhan Config
        private Label _lblHeroCity, _lblHeroPrayer, _lblHeroTime, _lblHeroCountdown;
        private ProgressBar _heroProgress;
        private Button _btnMute;
        private ListView _lvPrayers;
        private ComboBox _cmbAdhanPrayer, _cmbAdhanTrack;
        private CheckBox _chkAdhanEnabled, _chkPreAdhan;
        private NumericUpDown _numPreAdhanMin;
        private bool _loadingAdhanEditor = false;

        // Tab 2: Independent Prayer-Time Audio Adhkar
        private ListView _lvPrayerDhikr;

        // Tab 3: Multiple Custom Repeating Dhikr Alarms
        private ListView _lvDhikrAlarms;

        // Tab 4: Audio Library
        private ComboBox _cmbLibCategory;
        private ListView _lvAudioLib;
        private Label _lblLibStatus;

        // Tab 5: Settings
        private ComboBox _cmbCity, _cmbMethod, _cmbMadhhab;
        private CheckBox _chkFloating;
        private TrackBar _trkOpacity;
        private Label _lblUpdateStatus;

        private readonly HashSet<string> _firedKeys = new HashSet<string>();
        private readonly Dictionary<string, DateTime> _lastDhikrAlarmFire = new Dictionary<string, DateTime>();
        private bool _allowClose = false;
        private DateTime _lastUpdateCheck = DateTime.MinValue;
        private PrayerId _lastListPrayer = (PrayerId)(-1);
        private DateTime _lastListDate = DateTime.MinValue;
        private string _lastListCityId = "";
        private int _lastListMethod = -1;
        private int _lastListMadhhab = -1;

        public MainForm()
        {
            _settings = UserSettings.Load();

            Text = "سكينة — منبه الأذان والأذكار الصوتي (v" + AppMeta.CurrentVersion + ")";
            Size = new Size(590, 680);
            MinimumSize = new Size(540, 600);
            StartPosition = FormStartPosition.CenterScreen;
            RightToLeft = RightToLeft.Yes;
            RightToLeftLayout = true;
            Font = new Font("Segoe UI", 9.5f);
            BackColor = Color.FromArgb(248, 250, 252);

            _tray = new NotifyIcon();
            _tray.Icon = SystemIcons.Information;
            _tray.Text = "سكينة — منبه الأذان والأذكار";
            _tray.Visible = true;
            _tray.DoubleClick += delegate { ShowMain(); };

            ContextMenuStrip trayMenu = new ContextMenuStrip();
            trayMenu.RightToLeft = RightToLeft.Yes;
            trayMenu.Items.Add("فتح تطبيق سكينة", null, delegate { ShowMain(); });
            trayMenu.Items.Add("إيقاف الصوت الحالي", null, delegate { WinAudioEngine.Stop(); });
            trayMenu.Items.Add("إظهار / إخفاء الزر العائم", null, delegate { ToggleFloating(); });
            trayMenu.Items.Add("فحص التحديثات", null, delegate { CheckUpdatesAsync(false); });
            trayMenu.Items.Add(new ToolStripSeparator());
            trayMenu.Items.Add("إغلاق نهائي", null, delegate { _allowClose = true; Close(); });
            _tray.ContextMenuStrip = trayMenu;

            _floating = new FloatingClockForm(
                delegate { ShowMain(); },
                delegate { _settings.FloatingEnabled = false; _settings.Save(); _chkFloating.Checked = false; _floating.Hide(); },
                delegate { WinAudioEngine.Stop(); });

            BuildUi();
            Recalculate();
            RefreshUi();
            RefreshAdhanEditor();
            RefreshPrayerDhikrList();
            RefreshDhikrAlarmsList();
            RefreshAudioLibraryList();

            if (_settings.FloatingEnabled) _floating.Show();

            _tickTimer = new System.Windows.Forms.Timer();
            _tickTimer.Interval = 1000;
            _tickTimer.Tick += OnTick;
            _tickTimer.Start();

            Shown += delegate { CheckUpdatesAsync(true); };
        }

        private List<AudioTrackData> AllTracks()
        {
            List<AudioTrackData> list = Catalog.DefaultLibrary();
            foreach (AudioTrackData t in list)
            {
                if (_settings.DownloadedPaths != null && _settings.DownloadedPaths.ContainsKey(t.Id))
                {
                    t.LocalPath = _settings.DownloadedPaths[t.Id];
                }
                else
                {
                    string candidate = Path.Combine(UserSettings.AudioDir(), t.Id + ".mp3");
                    if (File.Exists(candidate)) t.LocalPath = candidate;
                }
            }
            if (_settings.CustomTracks != null) list.AddRange(_settings.CustomTracks);
            return list;
        }

        private AudioTrackData TrackById(string id)
        {
            List<AudioTrackData> all = AllTracks();
            foreach (AudioTrackData t in all) if (t.Id == id) return t;
            return all[0];
        }

        private void BuildUi()
        {
            _updateBar = new Panel();
            _updateBar.Dock = DockStyle.Top;
            _updateBar.Height = 42;
            _updateBar.BackColor = Color.FromArgb(204, 251, 241);
            _updateBar.Visible = false;
            _updateBar.Padding = new Padding(10, 6, 10, 6);

            Button btnDlUpdate = new Button();
            btnDlUpdate.Text = "تحميل التحديث";
            btnDlUpdate.Dock = DockStyle.Left;
            btnDlUpdate.Width = 110;
            btnDlUpdate.BackColor = Color.FromArgb(15, 118, 110);
            btnDlUpdate.ForeColor = Color.White;
            btnDlUpdate.FlatStyle = FlatStyle.Flat;
            btnDlUpdate.Click += delegate { if (!string.IsNullOrEmpty(_latestDownloadUrl)) { try { Process.Start(_latestDownloadUrl); } catch { } } };

            _lblUpdateBar = new Label();
            _lblUpdateBar.Dock = DockStyle.Fill;
            _lblUpdateBar.TextAlign = ContentAlignment.MiddleRight;
            _lblUpdateBar.ForeColor = Color.FromArgb(17, 94, 89);
            _lblUpdateBar.Font = new Font("Segoe UI", 9f, FontStyle.Bold);

            _updateBar.Controls.Add(_lblUpdateBar);
            _updateBar.Controls.Add(btnDlUpdate);

            TabControl tabs = new TabControl();
            tabs.Dock = DockStyle.Fill;
            tabs.RightToLeft = RightToLeft.Yes;
            tabs.RightToLeftLayout = true;

            TabPage tab1 = new TabPage("المواقيت والأذان");
            TabPage tab2 = new TabPage("أذكار وقت الصلاة");
            TabPage tab3 = new TabPage("منبهات الأذكار المتكررة");
            TabPage tab4 = new TabPage("مكتبة الصوتيات");
            TabPage tab5 = new TabPage("الإعدادات والتحديث");

            BuildPrayersTab(tab1);
            BuildPrayerDhikrTab(tab2);
            BuildDhikrAlarmsTab(tab3);
            BuildAudioLibraryTab(tab4);
            BuildSettingsTab(tab5);

            tabs.TabPages.Add(tab1);
            tabs.TabPages.Add(tab2);
            tabs.TabPages.Add(tab3);
            tabs.TabPages.Add(tab4);
            tabs.TabPages.Add(tab5);

            Controls.Add(tabs);
            Controls.Add(_updateBar);
        }

        // ==================== TAB 1: PRAYERS & SEPARATE ADHAN ENTRY ====================
        private void BuildPrayersTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(10);

            Panel hero = new Panel();
            hero.Dock = DockStyle.Top;
            hero.Height = 140;
            hero.BackColor = Color.FromArgb(15, 118, 110);

            _lblHeroCity = new Label();
            _lblHeroCity.ForeColor = Color.FromArgb(204, 251, 241);
            _lblHeroCity.Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
            _lblHeroCity.Location = new Point(260, 10);
            _lblHeroCity.Size = new Size(270, 22);
            _lblHeroCity.TextAlign = ContentAlignment.MiddleRight;

            _btnMute = new Button();
            _btnMute.Text = _settings.Muted ? "كتم عام: مفعل" : "الأصوات مفعّلة";
            _btnMute.BackColor = Color.FromArgb(19, 78, 74);
            _btnMute.ForeColor = Color.White;
            _btnMute.FlatStyle = FlatStyle.Flat;
            _btnMute.FlatAppearance.BorderSize = 0;
            _btnMute.Location = new Point(12, 8);
            _btnMute.Size = new Size(105, 28);
            _btnMute.Click += delegate
            {
                _settings.Muted = !_settings.Muted;
                _settings.Save();
                _btnMute.Text = _settings.Muted ? "كتم عام: مفعل" : "الأصوات مفعّلة";
                if (_settings.Muted) WinAudioEngine.Stop();
            };

            Button btnStopAudio = new Button();
            btnStopAudio.Text = "إيقاف الصوت ⏹";
            btnStopAudio.BackColor = Color.FromArgb(180, 83, 9);
            btnStopAudio.ForeColor = Color.White;
            btnStopAudio.FlatStyle = FlatStyle.Flat;
            btnStopAudio.FlatAppearance.BorderSize = 0;
            btnStopAudio.Location = new Point(124, 8);
            btnStopAudio.Size = new Size(110, 28);
            btnStopAudio.Click += delegate { WinAudioEngine.Stop(); };

            _lblHeroPrayer = new Label();
            _lblHeroPrayer.ForeColor = Color.White;
            _lblHeroPrayer.Font = new Font("Segoe UI", 22f, FontStyle.Bold);
            _lblHeroPrayer.Location = new Point(310, 42);
            _lblHeroPrayer.Size = new Size(220, 42);
            _lblHeroPrayer.TextAlign = ContentAlignment.MiddleRight;

            _lblHeroTime = new Label();
            _lblHeroTime.ForeColor = Color.FromArgb(204, 251, 241);
            _lblHeroTime.Location = new Point(310, 86);
            _lblHeroTime.Size = new Size(220, 22);
            _lblHeroTime.TextAlign = ContentAlignment.MiddleRight;

            _lblHeroCountdown = new Label();
            _lblHeroCountdown.ForeColor = Color.White;
            _lblHeroCountdown.Font = new Font("Consolas", 22f, FontStyle.Bold);
            _lblHeroCountdown.Location = new Point(12, 48);
            _lblHeroCountdown.Size = new Size(210, 44);
            _lblHeroCountdown.TextAlign = ContentAlignment.MiddleLeft;

            _heroProgress = new ProgressBar();
            _heroProgress.Location = new Point(12, 116);
            _heroProgress.Size = new Size(518, 10);
            _heroProgress.Maximum = 100;

            hero.Controls.Add(_lblHeroCity);
            hero.Controls.Add(_btnMute);
            hero.Controls.Add(btnStopAudio);
            hero.Controls.Add(_lblHeroPrayer);
            hero.Controls.Add(_lblHeroTime);
            hero.Controls.Add(_lblHeroCountdown);
            hero.Controls.Add(_heroProgress);

            // Dedicated Separate Adhan Entry Config Panel
            GroupBox grpAdhan = new GroupBox();
            grpAdhan.Text = "منبه دخول الأذان لكل صلاة (منفصل تماماً عن أذكار الصلاة)";
            grpAdhan.Dock = DockStyle.Bottom;
            grpAdhan.Height = 160;
            grpAdhan.Padding = new Padding(8);

            _cmbAdhanPrayer = new ComboBox();
            _cmbAdhanPrayer.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbAdhanPrayer.Items.AddRange(new object[] { "الفجر", "الظهر", "العصر", "المغرب", "العشاء" });
            _cmbAdhanPrayer.SelectedIndex = 0;
            _cmbAdhanPrayer.Location = new Point(380, 24);
            _cmbAdhanPrayer.Width = 140;
            _cmbAdhanPrayer.SelectedIndexChanged += delegate { RefreshAdhanEditor(); };

            _chkAdhanEnabled = new CheckBox();
            _chkAdhanEnabled.Text = "تفعيل الأذان لهذه الصلاة";
            _chkAdhanEnabled.Location = new Point(185, 26);
            _chkAdhanEnabled.Width = 180;
            _chkAdhanEnabled.CheckedChanged += delegate { SaveCurrentAdhanEditor(); };

            Button btnTestAdhan = new Button();
            btnTestAdhan.Text = "تجربة الصوت ▶";
            btnTestAdhan.Location = new Point(14, 22);
            btnTestAdhan.Size = new Size(120, 28);
            btnTestAdhan.Click += delegate
            {
                AudioTrackData tr = _cmbAdhanTrack.SelectedItem as AudioTrackData;
                if (tr != null) WinAudioEngine.PlayTrack(tr, 100);
            };

            Label lblTrack = new Label();
            lblTrack.Text = "صوت المؤذن:";
            lblTrack.Location = new Point(430, 64);
            lblTrack.Size = new Size(90, 22);

            _cmbAdhanTrack = new ComboBox();
            _cmbAdhanTrack.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbAdhanTrack.Location = new Point(14, 60);
            _cmbAdhanTrack.Width = 408;
            _cmbAdhanTrack.SelectedIndexChanged += delegate { SaveCurrentAdhanEditor(); };

            _chkPreAdhan = new CheckBox();
            _chkPreAdhan.Text = "تنبيه صوتي منفصل قبل الأذان بـ (دقائق):";
            _chkPreAdhan.Location = new Point(250, 102);
            _chkPreAdhan.Width = 270;
            _chkPreAdhan.CheckedChanged += delegate { SaveCurrentAdhanEditor(); };

            _numPreAdhanMin = new NumericUpDown();
            _numPreAdhanMin.Minimum = 1;
            _numPreAdhanMin.Maximum = 45;
            _numPreAdhanMin.Value = 10;
            _numPreAdhanMin.Location = new Point(160, 100);
            _numPreAdhanMin.Width = 75;
            _numPreAdhanMin.ValueChanged += delegate { SaveCurrentAdhanEditor(); };

            grpAdhan.Controls.Add(_cmbAdhanPrayer);
            grpAdhan.Controls.Add(_chkAdhanEnabled);
            grpAdhan.Controls.Add(btnTestAdhan);
            grpAdhan.Controls.Add(lblTrack);
            grpAdhan.Controls.Add(_cmbAdhanTrack);
            grpAdhan.Controls.Add(_chkPreAdhan);
            grpAdhan.Controls.Add(_numPreAdhanMin);

            _lvPrayers = new ListView();
            _lvPrayers.Dock = DockStyle.Fill;
            _lvPrayers.View = View.Details;
            _lvPrayers.FullRowSelect = true;
            _lvPrayers.GridLines = true;
            _lvPrayers.RightToLeft = RightToLeft.Yes;
            _lvPrayers.RightToLeftLayout = true;
            _lvPrayers.Columns.Add("الصلاة", 110);
            _lvPrayers.Columns.Add("الموعد", 105);
            _lvPrayers.Columns.Add("صوت الأذان المختار", 210);
            _lvPrayers.Columns.Add("الحالة", 95);

            page.Controls.Add(_lvPrayers);
            page.Controls.Add(grpAdhan);
            page.Controls.Add(hero);
        }

        private PrayerAdhanEntry FindAdhanConfig(string prayerKey)
        {
            foreach (PrayerAdhanEntry e in _settings.AdhanConfigs)
                if (e.PrayerKey == prayerKey) return e;
            return _settings.AdhanConfigs[0];
        }

        private void RefreshAdhanEditor()
        {
            if (_cmbAdhanPrayer == null || _cmbAdhanTrack == null) return;
            _loadingAdhanEditor = true;
            string pKey = _cmbAdhanPrayer.SelectedItem.ToString();
            PrayerAdhanEntry cfg = FindAdhanConfig(pKey);

            _cmbAdhanTrack.Items.Clear();
            int selIdx = 0;
            foreach (AudioTrackData t in AllTracks())
            {
                if (t.Category != "adhan") continue;
                int idx = _cmbAdhanTrack.Items.Add(t);
                if (t.Id == cfg.AudioId) selIdx = idx;
            }
            if (_cmbAdhanTrack.Items.Count > 0) _cmbAdhanTrack.SelectedIndex = selIdx;
            _chkAdhanEnabled.Checked = cfg.Enabled;
            _chkPreAdhan.Checked = cfg.PreAdhanEnabled;
            _numPreAdhanMin.Value = Math.Max(1, Math.Min(45, cfg.PreAdhanMinutes));
            _loadingAdhanEditor = false;
        }

        private void SaveCurrentAdhanEditor()
        {
            if (_loadingAdhanEditor) return;
            string pKey = _cmbAdhanPrayer.SelectedItem.ToString();
            PrayerAdhanEntry cfg = FindAdhanConfig(pKey);
            cfg.Enabled = _chkAdhanEnabled.Checked;
            AudioTrackData tr = _cmbAdhanTrack.SelectedItem as AudioTrackData;
            if (tr != null) cfg.AudioId = tr.Id;
            cfg.PreAdhanEnabled = _chkPreAdhan.Checked;
            cfg.PreAdhanMinutes = (int)_numPreAdhanMin.Value;
            _settings.Save();
            _lastListPrayer = (PrayerId)(-1);
            RefreshUi();
        }

        // ==================== TAB 2: SEPARATE PRAYER-TIME AUDIO ADHKAR ====================
        private void BuildPrayerDhikrTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(10);

            Label info = new Label();
            info.Text = "تذكير وقت الصلاة وأذكاره الصوتية الخاصة (منفرد تماماً عن صوت دخول الأذان — مثل دعاء ما بعد الأذان وأذكار ما بعد الصلاة):";
            info.Dock = DockStyle.Top;
            info.Height = 38;
            info.ForeColor = Color.FromArgb(15, 118, 110);
            info.Font = new Font("Segoe UI", 9f, FontStyle.Bold);

            Panel bar = new Panel();
            bar.Dock = DockStyle.Bottom;
            bar.Height = 42;

            Button btnAdd = new Button(); btnAdd.Text = "+ إضافة ذكر وقت صلاة"; btnAdd.Location = new Point(375, 6); btnAdd.Size = new Size(165, 30);
            btnAdd.BackColor = Color.FromArgb(15, 118, 110); btnAdd.ForeColor = Color.White; btnAdd.FlatStyle = FlatStyle.Flat;
            btnAdd.Click += delegate { OpenPrayerDhikrDialog(null); };

            Button btnToggle = new Button(); btnToggle.Text = "تفعيل / إيقاف"; btnToggle.Location = new Point(255, 6); btnToggle.Size = new Size(110, 30);
            btnToggle.Click += delegate
            {
                if (_lvPrayerDhikr.SelectedItems.Count == 0) return;
                PrayerTimeDhikrEntry rem = _lvPrayerDhikr.SelectedItems[0].Tag as PrayerTimeDhikrEntry;
                if (rem != null) { rem.Enabled = !rem.Enabled; _settings.Save(); RefreshPrayerDhikrList(); }
            };

            Button btnPlay = new Button(); btnPlay.Text = "تجربة ▶"; btnPlay.Location = new Point(155, 6); btnPlay.Size = new Size(92, 30);
            btnPlay.Click += delegate
            {
                if (_lvPrayerDhikr.SelectedItems.Count == 0) return;
                PrayerTimeDhikrEntry rem = _lvPrayerDhikr.SelectedItems[0].Tag as PrayerTimeDhikrEntry;
                if (rem != null) WinAudioEngine.PlayTrack(TrackById(rem.AudioId), 95);
            };

            Button btnEdit = new Button(); btnEdit.Text = "تعديل"; btnEdit.Location = new Point(80, 6); btnEdit.Size = new Size(68, 30);
            btnEdit.Click += delegate
            {
                if (_lvPrayerDhikr.SelectedItems.Count == 0) return;
                OpenPrayerDhikrDialog(_lvPrayerDhikr.SelectedItems[0].Tag as PrayerTimeDhikrEntry);
            };

            Button btnDel = new Button(); btnDel.Text = "حذف"; btnDel.Location = new Point(6, 6); btnDel.Size = new Size(68, 30);
            btnDel.Click += delegate
            {
                if (_lvPrayerDhikr.SelectedItems.Count == 0) return;
                PrayerTimeDhikrEntry rem = _lvPrayerDhikr.SelectedItems[0].Tag as PrayerTimeDhikrEntry;
                if (rem != null) { _settings.PrayerDhikrReminders.Remove(rem); _settings.Save(); RefreshPrayerDhikrList(); }
            };

            bar.Controls.AddRange(new Control[] { btnAdd, btnToggle, btnPlay, btnEdit, btnDel });

            _lvPrayerDhikr = new ListView();
            _lvPrayerDhikr.Dock = DockStyle.Fill;
            _lvPrayerDhikr.View = View.Details;
            _lvPrayerDhikr.FullRowSelect = true;
            _lvPrayerDhikr.GridLines = true;
            _lvPrayerDhikr.RightToLeft = RightToLeft.Yes;
            _lvPrayerDhikr.RightToLeftLayout = true;
            _lvPrayerDhikr.Columns.Add("الحالة", 65);
            _lvPrayerDhikr.Columns.Add("الذكر الصوتي", 145);
            _lvPrayerDhikr.Columns.Add("التوقيت والصلوات", 175);
            _lvPrayerDhikr.Columns.Add("الصوت المختار", 145);

            page.Controls.Add(_lvPrayerDhikr);
            page.Controls.Add(bar);
            page.Controls.Add(info);
        }

        private void RefreshPrayerDhikrList()
        {
            _lvPrayerDhikr.Items.Clear();
            foreach (PrayerTimeDhikrEntry r in _settings.PrayerDhikrReminders)
            {
                ListViewItem it = new ListViewItem(r.Enabled ? "مفعل ✓" : "متوقف");
                it.SubItems.Add(r.TitleAr);
                it.SubItems.Add(r.ScheduleText());
                it.SubItems.Add(TrackById(r.AudioId).TitleAr);
                it.Tag = r;
                _lvPrayerDhikr.Items.Add(it);
            }
        }

        private void OpenPrayerDhikrDialog(PrayerTimeDhikrEntry existing)
        {
            Form dlg = new Form();
            dlg.Text = existing == null ? "إضافة ذكر صوتي لوقت الصلاة" : "تعديل ذكر وقت الصلاة";
            dlg.Size = new Size(430, 420);
            dlg.StartPosition = FormStartPosition.CenterParent;
            dlg.RightToLeft = RightToLeft.Yes;
            dlg.RightToLeftLayout = true;
            dlg.FormBorderStyle = FormBorderStyle.FixedDialog;
            dlg.MaximizeBox = false;

            TextBox txtTitle = new TextBox { Text = existing != null ? existing.TitleAr : "دعاء ما بعد الأذان", Location = new Point(16, 30), Width = 376 };
            TextBox txtBody = new TextBox { Text = existing != null ? existing.DhikrText : "اللهم رب هذه الدعوة التامة...", Location = new Point(16, 82), Width = 376 };

            ComboBox cmbTrack = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, 134), Width = 376 };
            int tSel = 0;
            foreach (AudioTrackData t in AllTracks())
            {
                if (t.Category == "adhan") continue;
                int i = cmbTrack.Items.Add(t);
                if (existing != null && t.Id == existing.AudioId) tSel = i;
            }
            if (cmbTrack.Items.Count > 0) cmbTrack.SelectedIndex = tSel;

            ComboBox cmbRel = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(210, 186), Width = 182 };
            cmbRel.Items.Add("بعد الأذان");
            cmbRel.Items.Add("قبل الأذان");
            cmbRel.SelectedIndex = (existing != null && existing.BeforeAdhan) ? 1 : 0;

            NumericUpDown numMin = new NumericUpDown { Minimum = 1, Maximum = 60, Value = existing != null ? existing.OffsetMinutes : 5, Location = new Point(16, 186), Width = 90 };

            string[] pNames = new string[] { "الفجر", "الظهر", "العصر", "المغرب", "العشاء" };
            CheckBox[] pChecks = new CheckBox[5];
            for (int i = 0; i < 5; i++)
            {
                pChecks[i] = new CheckBox();
                pChecks[i].Text = pNames[i];
                pChecks[i].Width = 72;
                pChecks[i].Location = new Point(320 - i * 74, 240);
                pChecks[i].Checked = existing == null || existing.Prayers == null || existing.Prayers.Contains(pNames[i]);
                dlg.Controls.Add(pChecks[i]);
            }

            Button btnSave = new Button { Text = "حفظ", Location = new Point(16, 315), Size = new Size(120, 34), BackColor = Color.FromArgb(15, 118, 110), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnSave.Click += delegate
            {
                List<string> chosen = new List<string>();
                for (int i = 0; i < 5; i++) if (pChecks[i].Checked) chosen.Add(pNames[i]);
                if (chosen.Count == 0) chosen.Add("الفجر");
                AudioTrackData tr = cmbTrack.SelectedItem as AudioTrackData;
                PrayerTimeDhikrEntry target = existing ?? new PrayerTimeDhikrEntry { Id = "ptr_" + DateTime.Now.Ticks, Enabled = true };
                target.TitleAr = string.IsNullOrWhiteSpace(txtTitle.Text) ? "ذكر وقت الصلاة" : txtTitle.Text.Trim();
                target.DhikrText = txtBody.Text.Trim();
                target.AudioId = tr != null ? tr.Id : "prayer_after_adhan_dua";
                target.BeforeAdhan = cmbRel.SelectedIndex == 1;
                target.OffsetMinutes = (int)numMin.Value;
                target.Prayers = chosen;
                if (existing == null) _settings.PrayerDhikrReminders.Add(target);
                _settings.Save();
                RefreshPrayerDhikrList();
                dlg.Close();
            };

            dlg.Controls.Add(new Label { Text = "عنوان التذكير:", Location = new Point(16, 10), Width = 376 });
            dlg.Controls.Add(txtTitle);
            dlg.Controls.Add(new Label { Text = "نص الذكر / الدعاء:", Location = new Point(16, 62), Width = 376 });
            dlg.Controls.Add(txtBody);
            dlg.Controls.Add(new Label { Text = "الصوت من المكتبة:", Location = new Point(16, 114), Width = 376 });
            dlg.Controls.Add(cmbTrack);
            dlg.Controls.Add(new Label { Text = "التوقيت والدقائق:", Location = new Point(16, 166), Width = 376 });
            dlg.Controls.Add(cmbRel);
            dlg.Controls.Add(numMin);
            dlg.Controls.Add(new Label { Text = "الصلوات المشمولة:", Location = new Point(16, 220), Width = 376 });
            dlg.Controls.Add(btnSave);
            dlg.ShowDialog(this);
        }

        // ==================== TAB 3: MULTIPLE REPEATING DHIKR ALARMS ====================
        private void BuildDhikrAlarmsTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(10);

            Label info = new Label();
            info.Text = "منبهات صوتية متعددة ومتكررة للأذكار — اختر الأذكار والأصوات والتكرار وساعات العمل التي تناسب يومك:";
            info.Dock = DockStyle.Top;
            info.Height = 36;
            info.ForeColor = Color.FromArgb(15, 118, 110);
            info.Font = new Font("Segoe UI", 9f, FontStyle.Bold);

            Panel bar = new Panel();
            bar.Dock = DockStyle.Bottom;
            bar.Height = 42;

            Button btnAdd = new Button(); btnAdd.Text = "+ إضافة منبه ذكر جديد"; btnAdd.Location = new Point(375, 6); btnAdd.Size = new Size(165, 30);
            btnAdd.BackColor = Color.FromArgb(15, 118, 110); btnAdd.ForeColor = Color.White; btnAdd.FlatStyle = FlatStyle.Flat;
            btnAdd.Click += delegate { OpenDhikrAlarmDialog(null); };

            Button btnToggle = new Button(); btnToggle.Text = "تفعيل / إيقاف"; btnToggle.Location = new Point(255, 6); btnToggle.Size = new Size(110, 30);
            btnToggle.Click += delegate
            {
                if (_lvDhikrAlarms.SelectedItems.Count == 0) return;
                DhikrAlarmEntry a = _lvDhikrAlarms.SelectedItems[0].Tag as DhikrAlarmEntry;
                if (a != null) { a.Enabled = !a.Enabled; _settings.Save(); RefreshDhikrAlarmsList(); }
            };

            Button btnPlay = new Button(); btnPlay.Text = "تجربة ▶"; btnPlay.Location = new Point(155, 6); btnPlay.Size = new Size(92, 30);
            btnPlay.Click += delegate
            {
                if (_lvDhikrAlarms.SelectedItems.Count == 0) return;
                DhikrAlarmEntry a = _lvDhikrAlarms.SelectedItems[0].Tag as DhikrAlarmEntry;
                if (a != null) WinAudioEngine.PlayTrack(TrackById(a.AudioId), 90);
            };

            Button btnEdit = new Button(); btnEdit.Text = "تعديل"; btnEdit.Location = new Point(80, 6); btnEdit.Size = new Size(68, 30);
            btnEdit.Click += delegate
            {
                if (_lvDhikrAlarms.SelectedItems.Count == 0) return;
                OpenDhikrAlarmDialog(_lvDhikrAlarms.SelectedItems[0].Tag as DhikrAlarmEntry);
            };

            Button btnDel = new Button(); btnDel.Text = "حذف"; btnDel.Location = new Point(6, 6); btnDel.Size = new Size(68, 30);
            btnDel.Click += delegate
            {
                if (_lvDhikrAlarms.SelectedItems.Count == 0) return;
                DhikrAlarmEntry a = _lvDhikrAlarms.SelectedItems[0].Tag as DhikrAlarmEntry;
                if (a != null) { _settings.DhikrAlarms.Remove(a); _settings.Save(); RefreshDhikrAlarmsList(); }
            };

            bar.Controls.AddRange(new Control[] { btnAdd, btnToggle, btnPlay, btnEdit, btnDel });

            _lvDhikrAlarms = new ListView();
            _lvDhikrAlarms.Dock = DockStyle.Fill;
            _lvDhikrAlarms.View = View.Details;
            _lvDhikrAlarms.FullRowSelect = true;
            _lvDhikrAlarms.GridLines = true;
            _lvDhikrAlarms.RightToLeft = RightToLeft.Yes;
            _lvDhikrAlarms.RightToLeftLayout = true;
            _lvDhikrAlarms.Columns.Add("الحالة", 65);
            _lvDhikrAlarms.Columns.Add("اسم المنبه", 135);
            _lvDhikrAlarms.Columns.Add("التوقيت والتكرار", 190);
            _lvDhikrAlarms.Columns.Add("الصوت المختار", 140);

            page.Controls.Add(_lvDhikrAlarms);
            page.Controls.Add(bar);
            page.Controls.Add(info);
        }

        private void RefreshDhikrAlarmsList()
        {
            _lvDhikrAlarms.Items.Clear();
            foreach (DhikrAlarmEntry a in _settings.DhikrAlarms)
            {
                ListViewItem it = new ListViewItem(a.Enabled ? "مفعل ✓" : "متوقف");
                it.SubItems.Add(a.TitleAr);
                it.SubItems.Add(a.ScheduleText());
                it.SubItems.Add(TrackById(a.AudioId).TitleAr);
                it.Tag = a;
                _lvDhikrAlarms.Items.Add(it);
            }
        }

        private void OpenDhikrAlarmDialog(DhikrAlarmEntry existing)
        {
            Form dlg = new Form();
            dlg.Text = existing == null ? "إضافة منبه ذكر صوتي جديد" : "تعديل منبه الذكر";
            dlg.Size = new Size(440, 470);
            dlg.StartPosition = FormStartPosition.CenterParent;
            dlg.RightToLeft = RightToLeft.Yes;
            dlg.RightToLeftLayout = true;
            dlg.FormBorderStyle = FormBorderStyle.FixedDialog;
            dlg.MaximizeBox = false;

            TextBox txtTitle = new TextBox { Text = existing != null ? existing.TitleAr : "تذكير بالذكر", Location = new Point(16, 30), Width = 386 };
            TextBox txtBody = new TextBox { Text = existing != null ? existing.DhikrText : "سبحان الله وبحمده، سبحان الله العظيم", Location = new Point(16, 82), Width = 386 };

            ComboBox cmbTrack = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, 134), Width = 386 };
            int tSel = 0;
            foreach (AudioTrackData t in AllTracks())
            {
                if (t.Category == "adhan") continue;
                int i = cmbTrack.Items.Add(t);
                if (existing != null && t.Id == existing.AudioId) tSel = i;
            }
            if (cmbTrack.Items.Count > 0) cmbTrack.SelectedIndex = tSel;

            ComboBox cmbMode = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, 186), Width = 386 };
            cmbMode.Items.Add("متكرر كل مدة (دقائق) خلال ساعات محددة");
            cmbMode.Items.Add("وقت ثابت محدد يومياً (ساعة ودقيقة)");
            cmbMode.SelectedIndex = (existing != null && existing.IsFixedTime) ? 1 : 0;

            NumericUpDown numInt = new NumericUpDown { Minimum = 5, Maximum = 360, Value = existing != null ? existing.IntervalMinutes : 30, Location = new Point(310, 240), Width = 90 };
            NumericUpDown numStart = new NumericUpDown { Minimum = 0, Maximum = 23, Value = existing != null ? existing.StartHour : 8, Location = new Point(170, 240), Width = 70 };
            NumericUpDown numEnd = new NumericUpDown { Minimum = 0, Maximum = 23, Value = existing != null ? existing.EndHour : 23, Location = new Point(20, 240), Width = 70 };

            NumericUpDown numFixH = new NumericUpDown { Minimum = 0, Maximum = 23, Value = existing != null ? existing.FixedHour : 7, Location = new Point(240, 295), Width = 75 };
            NumericUpDown numFixM = new NumericUpDown { Minimum = 0, Maximum = 59, Value = existing != null ? existing.FixedMinute : 0, Location = new Point(100, 295), Width = 75 };

            CheckBox chkFri = new CheckBox { Text = "تفعيل يوم الجمعة فقط", Checked = existing != null && existing.FridayOnly, Location = new Point(16, 336), Width = 240 };

            Button btnSave = new Button { Text = "حفظ المنبه", Location = new Point(16, 376), Size = new Size(130, 34), BackColor = Color.FromArgb(15, 118, 110), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnSave.Click += delegate
            {
                AudioTrackData tr = cmbTrack.SelectedItem as AudioTrackData;
                DhikrAlarmEntry a = existing ?? new DhikrAlarmEntry { Id = "da_" + DateTime.Now.Ticks, Enabled = true };
                a.TitleAr = string.IsNullOrWhiteSpace(txtTitle.Text) ? "منبه ذكر" : txtTitle.Text.Trim();
                a.DhikrText = txtBody.Text.Trim();
                a.AudioId = tr != null ? tr.Id : "dhikr_salawat";
                a.IsFixedTime = cmbMode.SelectedIndex == 1;
                a.IntervalMinutes = (int)numInt.Value;
                a.StartHour = (int)numStart.Value;
                a.EndHour = (int)numEnd.Value;
                a.FixedHour = (int)numFixH.Value;
                a.FixedMinute = (int)numFixM.Value;
                a.FridayOnly = chkFri.Checked;
                if (existing == null) _settings.DhikrAlarms.Add(a);
                _settings.Save();
                RefreshDhikrAlarmsList();
                dlg.Close();
            };

            dlg.Controls.AddRange(new Control[]
            {
                new Label { Text = "اسم المنبه:", Location = new Point(16, 10), Width = 386 }, txtTitle,
                new Label { Text = "نص الذكر:", Location = new Point(16, 62), Width = 386 }, txtBody,
                new Label { Text = "الصوت من المكتبة:", Location = new Point(16, 114), Width = 386 }, cmbTrack,
                new Label { Text = "نوع التوقيت:", Location = new Point(16, 166), Width = 386 }, cmbMode,
                new Label { Text = "كل (دقيقة)     |     من الساعة     |     إلى الساعة:", Location = new Point(16, 220), Width = 386 }, numInt, numStart, numEnd,
                new Label { Text = "في حالة الوقت الثابت — الساعة (0-23) والدقيقة:", Location = new Point(16, 275), Width = 386 }, numFixH, numFixM,
                chkFri, btnSave
            });
            dlg.ShowDialog(this);
        }

        // ==================== TAB 4: AUDIO LIBRARY (DOWNLOAD + IMPORT MP3/WAV) ====================
        private void BuildAudioLibraryTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(10);

            Panel topBar = new Panel { Dock = DockStyle.Top, Height = 40 };
            _cmbLibCategory = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(310, 6), Width = 230 };
            _cmbLibCategory.Items.AddRange(new object[] { "أصوات الأذان", "أذكار وأدعية وقت الصلاة", "أذكار وأدعية متكررة" });
            _cmbLibCategory.SelectedIndex = 0;
            _cmbLibCategory.SelectedIndexChanged += delegate { RefreshAudioLibraryList(); };

            Button btnImport = new Button { Text = "+ إضافة ملف MP3 / WAV من الكمبيوتر", Location = new Point(8, 5), Size = new Size(260, 30), BackColor = Color.FromArgb(15, 118, 110), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnImport.Click += delegate { ImportLocalAudioFile(); };

            topBar.Controls.Add(_cmbLibCategory);
            topBar.Controls.Add(btnImport);

            Panel bottomBar = new Panel { Dock = DockStyle.Bottom, Height = 66 };
            Button btnPlay = new Button { Text = "تشغيل تجريبي ▶", Location = new Point(410, 6), Size = new Size(130, 30) };
            btnPlay.Click += delegate
            {
                if (_lvAudioLib.SelectedItems.Count == 0) return;
                AudioTrackData tr = _lvAudioLib.SelectedItems[0].Tag as AudioTrackData;
                if (tr != null) WinAudioEngine.PlayTrack(tr, 100);
            };

            Button btnStop = new Button { Text = "إيقاف ⏹", Location = new Point(310, 6), Size = new Size(92, 30) };
            btnStop.Click += delegate { WinAudioEngine.Stop(); };

            Button btnDownload = new Button { Text = "تحميل الصوت أوفلاين ⬇", Location = new Point(120, 6), Size = new Size(180, 30) };
            btnDownload.Click += delegate { DownloadSelectedAudio(); };

            Button btnDelCustom = new Button { Text = "حذف مخصص", Location = new Point(8, 6), Size = new Size(102, 30) };
            btnDelCustom.Click += delegate
            {
                if (_lvAudioLib.SelectedItems.Count == 0) return;
                AudioTrackData tr = _lvAudioLib.SelectedItems[0].Tag as AudioTrackData;
                if (tr != null && tr.IsUserCustom)
                {
                    _settings.CustomTracks.RemoveAll(delegate(AudioTrackData x) { return x.Id == tr.Id; });
                    _settings.Save();
                    RefreshAudioLibraryList();
                    RefreshAdhanEditor();
                }
            };

            _lblLibStatus = new Label { Location = new Point(8, 40), Size = new Size(530, 22), ForeColor = Color.FromArgb(15, 118, 110), Text = "اختر أي صوت لمعاينته أو تحميله أوفلاين، أو أضف ملفاتك الخاصة من جهازك." };
            bottomBar.Controls.AddRange(new Control[] { btnPlay, btnStop, btnDownload, btnDelCustom, _lblLibStatus });

            _lvAudioLib = new ListView();
            _lvAudioLib.Dock = DockStyle.Fill;
            _lvAudioLib.View = View.Details;
            _lvAudioLib.FullRowSelect = true;
            _lvAudioLib.GridLines = true;
            _lvAudioLib.RightToLeft = RightToLeft.Yes;
            _lvAudioLib.RightToLeftLayout = true;
            _lvAudioLib.Columns.Add("اسم الصوت", 190);
            _lvAudioLib.Columns.Add("الوصف", 210);
            _lvAudioLib.Columns.Add("الحالة", 130);

            page.Controls.Add(_lvAudioLib);
            page.Controls.Add(bottomBar);
            page.Controls.Add(topBar);
        }

        private string CurrentLibCategoryKey()
        {
            if (_cmbLibCategory.SelectedIndex == 0) return "adhan";
            if (_cmbLibCategory.SelectedIndex == 1) return "prayer";
            return "dhikr";
        }

        private void RefreshAudioLibraryList()
        {
            string cat = CurrentLibCategoryKey();
            _lvAudioLib.Items.Clear();
            foreach (AudioTrackData t in AllTracks())
            {
                if (t.Category != cat) continue;
                string st = t.IsUserCustom ? "ملفك المخصص ✓" :
                    ((!string.IsNullOrEmpty(t.LocalPath) && File.Exists(t.LocalPath)) ? "محمّل أوفلاين ✓" :
                    (t.IsBuiltIn ? "مدمج أوفلاين ✓" : "قابل للتحميل ⬇"));
                ListViewItem it = new ListViewItem(t.TitleAr);
                it.SubItems.Add(t.SubtitleAr ?? "");
                it.SubItems.Add(st);
                it.Tag = t;
                _lvAudioLib.Items.Add(it);
            }
        }

        private void ImportLocalAudioFile()
        {
            using (OpenFileDialog ofd = new OpenFileDialog())
            {
                ofd.Title = "اختر ملف صوتي (MP3 أو WAV)";
                ofd.Filter = "Audio Files (*.mp3;*.wav)|*.mp3;*.wav|All Files (*.*)|*.*";
                if (ofd.ShowDialog(this) != DialogResult.OK) return;

                try
                {
                    string ext = Path.GetExtension(ofd.FileName);
                    string id = "custom_" + DateTime.Now.Ticks;
                    string dest = Path.Combine(UserSettings.AudioDir(), id + ext);
                    File.Copy(ofd.FileName, dest, true);

                    string cat = CurrentLibCategoryKey();
                    AudioTrackData custom = new AudioTrackData
                    {
                        Id = id,
                        TitleAr = Path.GetFileNameWithoutExtension(ofd.FileName),
                        SubtitleAr = "ملف صوتي مضاف من الكمبيوتر",
                        Category = cat,
                        LocalPath = dest,
                        IsUserCustom = true,
                        ToneKey = cat == "adhan" ? "adhan_chime" : "gentle"
                    };
                    _settings.CustomTracks.Add(custom);
                    _settings.Save();
                    RefreshAudioLibraryList();
                    RefreshAdhanEditor();
                    _lblLibStatus.Text = "تمت إضافة الملف بنجاح: " + custom.TitleAr;
                }
                catch (Exception ex) { _lblLibStatus.Text = "تعذر إضافة الملف: " + ex.Message; }
            }
        }

        private void DownloadSelectedAudio()
        {
            if (_lvAudioLib.SelectedItems.Count == 0) return;
            AudioTrackData tr = _lvAudioLib.SelectedItems[0].Tag as AudioTrackData;
            if (tr == null || string.IsNullOrEmpty(tr.DownloadUrl))
            {
                _lblLibStatus.Text = "هذا الصوت مدمج ويعمل أوفلاين بالفعل ✓";
                return;
            }
            _lblLibStatus.Text = "جارٍ تحميل «" + tr.TitleAr + "»...";
            ThreadPool.QueueUserWorkItem(delegate
            {
                string saved = WinAudioEngine.DownloadTrack(tr);
                try
                {
                    if (!IsHandleCreated || IsDisposed) return;
                    BeginInvoke((MethodInvoker)delegate
                    {
                        if (!string.IsNullOrEmpty(saved))
                        {
                            _settings.DownloadedPaths[tr.Id] = saved;
                            _settings.Save();
                            RefreshAudioLibraryList();
                            _lblLibStatus.Text = "تم تحميل «" + tr.TitleAr + "» بنجاح وسيعمل أوفلاين ✓";
                        }
                        else
                        {
                            _lblLibStatus.Text = "تعذر التحميل حالياً — يمكنك إضافة أي ملف MP3 مباشرة من جهازك.";
                        }
                    });
                }
                catch { }
            });
        }

        // ==================== TAB 5: SETTINGS & AUTO-UPDATE ====================
        private void BuildSettingsTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.AutoScroll = true;
            page.Padding = new Padding(12);
            int y = 12;

            page.Controls.Add(new Label { Text = "المدينة:", Location = new Point(16, y), Size = new Size(500, 20), Font = new Font("Segoe UI", 9f, FontStyle.Bold) });
            _cmbCity = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, y + 22), Width = 500 };
            foreach (CityInfo c in Catalog.Cities) _cmbCity.Items.Add(c);
            _cmbCity.SelectedItem = Catalog.FindCity(_settings.CityId);
            _cmbCity.SelectedIndexChanged += delegate
            {
                CityInfo c = _cmbCity.SelectedItem as CityInfo;
                if (c == null) return;
                _settings.CityId = c.Id;
                _settings.MethodIndex = (int)c.DefaultMethod;
                _cmbMethod.SelectedIndex = _settings.MethodIndex;
                _settings.Save();
                Recalculate(); RefreshUi();
            };
            page.Controls.Add(_cmbCity); y += 60;

            page.Controls.Add(new Label { Text = "طريقة الحساب:", Location = new Point(16, y), Size = new Size(500, 20), Font = new Font("Segoe UI", 9f, FontStyle.Bold) });
            _cmbMethod = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, y + 22), Width = 500 };
            foreach (CalcMethod m in Enum.GetValues(typeof(CalcMethod))) _cmbMethod.Items.Add(Catalog.MethodArabicName(m));
            _cmbMethod.SelectedIndex = _settings.MethodIndex;
            _cmbMethod.SelectedIndexChanged += delegate { _settings.MethodIndex = _cmbMethod.SelectedIndex; _settings.Save(); Recalculate(); RefreshUi(); };
            page.Controls.Add(_cmbMethod); y += 60;

            page.Controls.Add(new Label { Text = "مذهب العصر:", Location = new Point(16, y), Size = new Size(500, 20), Font = new Font("Segoe UI", 9f, FontStyle.Bold) });
            _cmbMadhhab = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(16, y + 22), Width = 500 };
            _cmbMadhhab.Items.AddRange(new object[] { "الجمهور (الشافعي / المالكي / الحنبلي)", "الحنفي" });
            _cmbMadhhab.SelectedIndex = _settings.MadhhabIndex;
            _cmbMadhhab.SelectedIndexChanged += delegate { _settings.MadhhabIndex = _cmbMadhhab.SelectedIndex; _settings.Save(); Recalculate(); RefreshUi(); };
            page.Controls.Add(_cmbMadhhab); y += 62;

            _chkFloating = new CheckBox { Text = "إظهار الزر العائم (الساعة المصغرة) فوق جميع النوافذ", Checked = _settings.FloatingEnabled, Location = new Point(16, y), Width = 500 };
            _chkFloating.CheckedChanged += delegate { _settings.FloatingEnabled = _chkFloating.Checked; _settings.Save(); if (_settings.FloatingEnabled) _floating.Show(); else _floating.Hide(); };
            page.Controls.Add(_chkFloating); y += 34;

            page.Controls.Add(new Label { Text = "شفافية الزر العائم:", Location = new Point(16, y), Size = new Size(500, 20), Font = new Font("Segoe UI", 9f, FontStyle.Bold) });
            _trkOpacity = new TrackBar { Minimum = 40, Maximum = 100, Value = (int)Math.Round(_settings.FloatingOpacity * 100), TickFrequency = 10, Location = new Point(16, y + 20), Width = 500 };
            _trkOpacity.Scroll += delegate { _settings.FloatingOpacity = _trkOpacity.Value / 100.0; _settings.Save(); RefreshUi(); };
            page.Controls.Add(_trkOpacity); y += 74;

            Button btnCheckUpdate = new Button { Text = "فحص التحديثات الآن (GitHub Releases — v" + AppMeta.CurrentVersion + ")", Location = new Point(16, y), Size = new Size(500, 36), BackColor = Color.FromArgb(15, 118, 110), ForeColor = Color.White, FlatStyle = FlatStyle.Flat };
            btnCheckUpdate.Click += delegate { CheckUpdatesAsync(false); };
            page.Controls.Add(btnCheckUpdate); y += 44;

            _lblUpdateStatus = new Label { Location = new Point(16, y), Size = new Size(500, 36), ForeColor = Color.FromArgb(71, 85, 105), Text = "التحديث الآلي مرتبط بمستودع " + AppMeta.GithubOwner + "/" + AppMeta.GithubRepo };
            page.Controls.Add(_lblUpdateStatus);
        }

        // ==================== CORE ENGINE LOOP (3 INDEPENDENT ENGINES) ====================
        private void Recalculate()
        {
            DateTime now = DateTime.Now;
            CityInfo city = Catalog.FindCity(_settings.CityId);
            CalcMethod m = (CalcMethod)_settings.MethodIndex;
            Madhhab md = (Madhhab)_settings.MadhhabIndex;
            _today = PrayerCalc.Calculate(now, city, m, md);
            _tomorrow = PrayerCalc.Calculate(now.AddDays(1), city, m, md);
            _yesterday = PrayerCalc.Calculate(now.AddDays(-1), city, m, md);
            _next = PrayerCalc.NextPrayer(now, _today, _tomorrow, _yesterday);
        }

        private void RefreshUi()
        {
            CityInfo city = Catalog.FindCity(_settings.CityId);
            string nextName = Catalog.PrayerArabicName(_next.Prayer);
            string cd = PrayerCalc.FormatCountdown(_next.Remaining);

            _lblHeroCity.Text = city.ToString();
            _lblHeroPrayer.Text = nextName;
            _lblHeroTime.Text = "الموعد: " + PrayerCalc.FormatArabicTime(_next.Time);
            _lblHeroCountdown.Text = cd;
            _heroProgress.Value = Math.Max(0, Math.Min(100, (int)Math.Round(_next.Progress * 100)));

            string trayText = string.Format("سكينة • {0} بعد {1}", nextName, cd);
            if (trayText.Length > 63) trayText = trayText.Substring(0, 63);
            _tray.Text = trayText;

            _floating.UpdateDisplay(nextName, cd, _settings.FloatingOpacity, _next.Remaining.TotalMinutes < 10);

            bool changed = _lastListPrayer != _next.Prayer || _lastListDate != _today.Date ||
                _lastListCityId != _settings.CityId || _lastListMethod != _settings.MethodIndex || _lastListMadhhab != _settings.MadhhabIndex;

            if (changed)
            {
                _lastListPrayer = _next.Prayer; _lastListDate = _today.Date;
                _lastListCityId = _settings.CityId; _lastListMethod = _settings.MethodIndex; _lastListMadhhab = _settings.MadhhabIndex;

                _lvPrayers.BeginUpdate();
                _lvPrayers.Items.Clear();
                AddPrayerRow(PrayerId.Fajr, _today.Fajr);
                AddPrayerRow(PrayerId.Sunrise, _today.Sunrise);
                AddPrayerRow(PrayerId.Dhuhr, _today.Dhuhr);
                AddPrayerRow(PrayerId.Asr, _today.Asr);
                AddPrayerRow(PrayerId.Maghrib, _today.Maghrib);
                AddPrayerRow(PrayerId.Isha, _today.Isha);
                _lvPrayers.EndUpdate();
            }
        }

        private void AddPrayerRow(PrayerId id, DateTime time)
        {
            string pName = Catalog.PrayerArabicName(id);
            bool isNext = id == _next.Prayer && id != PrayerId.Sunrise;
            string voiceLabel = id == PrayerId.Sunrise ? "—" :
                (FindAdhanConfig(pName).Enabled ? TrackById(FindAdhanConfig(pName).AudioId).TitleAr : "صامت");

            ListViewItem item = new ListViewItem(pName);
            item.SubItems.Add(PrayerCalc.FormatArabicTime(time));
            item.SubItems.Add(voiceLabel);
            item.SubItems.Add(isNext ? "الصلاة القادمة" : (time < DateTime.Now ? "انتهى" : "قادم"));
            if (isNext) { item.BackColor = Color.FromArgb(204, 251, 241); item.Font = new Font("Segoe UI", 10f, FontStyle.Bold); }
            _lvPrayers.Items.Add(item);
        }

        private void OnTick(object sender, EventArgs e)
        {
            DateTime now = DateTime.Now;
            if (now.Day != _today.Date.Day) { _firedKeys.Clear(); Recalculate(); }
            else { _next = PrayerCalc.NextPrayer(now, _today, _tomorrow, _yesterday); }

            RefreshUi();
            EvaluateAllAlarms(now);

            if ((now - _lastUpdateCheck).TotalHours >= 2) CheckUpdatesAsync(true);
        }

        private void EvaluateAllAlarms(DateTime now)
        {
            if (_settings.Muted) return;

            string[] pNames = new string[] { "الفجر", "الظهر", "العصر", "المغرب", "العشاء" };
            DateTime[] pTimes = new DateTime[] { _today.Fajr, _today.Dhuhr, _today.Asr, _today.Maghrib, _today.Isha };

            // ENGINE 1: Separate Adhan Entry Alarm
            for (int i = 0; i < pNames.Length; i++)
            {
                PrayerAdhanEntry cfg = FindAdhanConfig(pNames[i]);
                if (!cfg.Enabled) continue;

                double diff = (now - pTimes[i]).TotalSeconds;
                string key = pTimes[i].ToString("yyyyMMddHHmm") + "_adhan_" + pNames[i];
                if (diff >= 0 && diff <= 2 && !_firedKeys.Contains(key))
                {
                    _firedKeys.Add(key);
                    AudioTrackData tr = TrackById(cfg.AudioId);
                    WinAudioEngine.PlayTrack(tr, cfg.Volume > 0 ? cfg.Volume : 100);
                    _tray.ShowBalloonTip(7000, "دخول وقت صلاة " + pNames[i], tr.TitleAr + " — حيّ على الصلاة", ToolTipIcon.Info);
                }

                if (cfg.PreAdhanEnabled && cfg.PreAdhanMinutes > 0)
                {
                    DateTime pre = pTimes[i].AddMinutes(-cfg.PreAdhanMinutes);
                    double preDiff = (now - pre).TotalSeconds;
                    string preKey = pTimes[i].ToString("yyyyMMddHHmm") + "_pre_" + pNames[i];
                    if (preDiff >= 0 && preDiff <= 2 && !_firedKeys.Contains(preKey))
                    {
                        _firedKeys.Add(preKey);
                        WinAudioEngine.PlayTrack(TrackById(cfg.PreAdhanAudioId), 90);
                        _tray.ShowBalloonTip(6000, "تنبيه قبل أذان " + pNames[i], "متبقي " + cfg.PreAdhanMinutes + " دقيقة على الأذان", ToolTipIcon.Info);
                    }
                }
            }

            // ENGINE 2: Independent Prayer-Time Audio Adhkar
            foreach (PrayerTimeDhikrEntry rem in _settings.PrayerDhikrReminders)
            {
                if (!rem.Enabled) continue;
                for (int i = 0; i < pNames.Length; i++)
                {
                    if (rem.Prayers != null && !rem.Prayers.Contains(pNames[i])) continue;
                    DateTime target = rem.BeforeAdhan ? pTimes[i].AddMinutes(-rem.OffsetMinutes) : pTimes[i].AddMinutes(rem.OffsetMinutes);
                    double diff = (now - target).TotalSeconds;
                    string key = pTimes[i].ToString("yyyyMMddHHmm") + "_ptr_" + rem.Id + "_" + pNames[i];
                    if (diff >= 0 && diff <= 2 && !_firedKeys.Contains(key))
                    {
                        _firedKeys.Add(key);
                        WinAudioEngine.PlayTrack(TrackById(rem.AudioId), 95);
                        _tray.ShowBalloonTip(7000, rem.TitleAr + " (" + pNames[i] + ")", rem.DhikrText, ToolTipIcon.Info);
                    }
                }
            }

            // ENGINE 3: Multiple Custom Repeating & Fixed Dhikr Audio Alarms
            foreach (DhikrAlarmEntry alarm in _settings.DhikrAlarms)
            {
                if (!alarm.Enabled) continue;
                if (alarm.FridayOnly && now.DayOfWeek != DayOfWeek.Friday) continue;

                DateTime lastFire;
                bool hasLast = _lastDhikrAlarmFire.TryGetValue(alarm.Id, out lastFire);
                bool shouldFire = false;

                if (alarm.IsFixedTime)
                {
                    if (now.Hour == alarm.FixedHour && now.Minute == alarm.FixedMinute && now.Second <= 2)
                    {
                        if (!hasLast || lastFire.Date != now.Date || lastFire.Hour != now.Hour || lastFire.Minute != now.Minute)
                            shouldFire = true;
                    }
                }
                else
                {
                    bool inRange = alarm.StartHour <= alarm.EndHour
                        ? (now.Hour >= alarm.StartHour && now.Hour <= alarm.EndHour)
                        : (now.Hour >= alarm.StartHour || now.Hour <= alarm.EndHour);
                    if (inRange)
                    {
                        if (!hasLast)
                        {
                            int mod = (now.Hour * 60 + now.Minute) % Math.Max(5, alarm.IntervalMinutes);
                            if (now.Second <= 2 && mod == 0) shouldFire = true;
                        }
                        else if ((now - lastFire).TotalMinutes >= Math.Max(5, alarm.IntervalMinutes))
                        {
                            shouldFire = true;
                        }
                    }
                }

                if (shouldFire)
                {
                    _lastDhikrAlarmFire[alarm.Id] = now;
                    WinAudioEngine.PlayTrack(TrackById(alarm.AudioId), 90);
                    _tray.ShowBalloonTip(6000, alarm.TitleAr, alarm.DhikrText, ToolTipIcon.None);
                }
            }
        }

        private void ToggleFloating()
        {
            _settings.FloatingEnabled = !_settings.FloatingEnabled;
            _settings.Save();
            _chkFloating.Checked = _settings.FloatingEnabled;
            if (_settings.FloatingEnabled) _floating.Show(); else _floating.Hide();
        }

        private void ShowMain() { Show(); WindowState = FormWindowState.Normal; Activate(); }

        private void CheckUpdatesAsync(bool silent)
        {
            _lastUpdateCheck = DateTime.Now;
            if (!silent && _lblUpdateStatus != null) _lblUpdateStatus.Text = "جارٍ فحص التحديثات من GitHub Releases...";
            ThreadPool.QueueUserWorkItem(delegate
            {
                GitHubUpdater.UpdateInfo info = GitHubUpdater.Check();
                try
                {
                    if (!IsHandleCreated || IsDisposed) return;
                    BeginInvoke((MethodInvoker)delegate
                    {
                        if (!string.IsNullOrEmpty(info.Error)) { if (!silent) _lblUpdateStatus.Text = "تعذر الاتصال: " + info.Error; return; }
                        if (info.HasUpdate)
                        {
                            _latestDownloadUrl = info.DownloadUrl;
                            _lblUpdateBar.Text = "تحديث جديد متاح (" + info.LatestTag + ") — الإصدار الحالي v" + AppMeta.CurrentVersion;
                            _updateBar.Visible = true;
                            _lblUpdateStatus.Text = "يتوفر إصدار جديد: " + info.LatestTag;
                            _tray.ShowBalloonTip(6000, "تحديث جديد لتطبيق سكينة", "الإصدار " + info.LatestTag + " متاح الآن للتحميل", ToolTipIcon.Info);
                        }
                        else if (!silent) { _lblUpdateStatus.Text = "التطبيق محدّث على آخر إصدار (v" + AppMeta.CurrentVersion + ") ✓"; }
                    });
                }
                catch { }
            });
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (!_allowClose && e.CloseReason == CloseReason.UserClosing)
            {
                e.Cancel = true; Hide();
                _tray.ShowBalloonTip(3000, "سكينة يعمل في الخلفية", "المنبهات الصوتية والزر العائم مستمرة في شريط المهام", ToolTipIcon.None);
                return;
            }
            WinAudioEngine.Stop();
            _tray.Visible = false; _tray.Dispose();
            _floating.Close();
            base.OnFormClosing(e);
        }
    }

    internal static class Program
    {
        [STAThread]
        private static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new MainForm());
        }
    }
}
