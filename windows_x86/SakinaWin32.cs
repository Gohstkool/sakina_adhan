using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.Media;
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
        public const string CurrentVersion = "1.0.1";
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
            Id = id;
            NameAr = nameAr;
            CountryAr = countryAr;
            Lat = lat;
            Lon = lon;
            Tz = tz;
            DefaultMethod = method;
        }

        public override string ToString()
        {
            return NameAr + "، " + CountryAr;
        }
    }

    internal class DhikrEntry
    {
        public string Category;
        public string Text;
        public int Target;
        public int Remaining;

        public DhikrEntry(string category, string text, int target)
        {
            Category = category;
            Text = text;
            Target = target;
            Remaining = target;
        }
    }

    internal class DailySchedule
    {
        public DateTime Date;
        public DateTime Fajr;
        public DateTime Sunrise;
        public DateTime Dhuhr;
        public DateTime Asr;
        public DateTime Maghrib;
        public DateTime Isha;
    }

    internal class NextPrayerResult
    {
        public PrayerId Prayer;
        public DateTime Time;
        public DateTime PreviousTime;
        public TimeSpan Remaining;
        public double Progress;
    }

    internal class UserSettings
    {
        public string CityId = "cairo";
        public CalcMethod Method = CalcMethod.Egyptian;
        public Madhhab AsrMadhhab = Madhhab.Shafii;
        public int PreAdhanMinutes = 10;
        public int PeriodicDhikrMinutes = 45;
        public bool PeriodicDhikrEnabled = true;
        public bool FloatingEnabled = true;
        public double FloatingOpacity = 0.94;
        public bool Muted = false;

        private static string SettingsPath()
        {
            string dir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                "SakinaAdhan");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            return Path.Combine(dir, "settings.ini");
        }

        public static UserSettings Load()
        {
            UserSettings s = new UserSettings();
            try
            {
                string path = SettingsPath();
                if (!File.Exists(path)) return s;
                string[] lines = File.ReadAllLines(path, Encoding.UTF8);
                foreach (string raw in lines)
                {
                    int idx = raw.IndexOf('=');
                    if (idx <= 0) continue;
                    string k = raw.Substring(0, idx).Trim();
                    string v = raw.Substring(idx + 1).Trim();
                    if (k == "CityId") s.CityId = v;
                    else if (k == "Method") { CalcMethod m; if (Enum.TryParse<CalcMethod>(v, out m)) s.Method = m; }
                    else if (k == "AsrMadhhab") { Madhhab md; if (Enum.TryParse<Madhhab>(v, out md)) s.AsrMadhhab = md; }
                    else if (k == "PreAdhanMinutes") { int n; if (int.TryParse(v, out n)) s.PreAdhanMinutes = Math.Max(0, Math.Min(30, n)); }
                    else if (k == "PeriodicDhikrMinutes") { int n; if (int.TryParse(v, out n)) s.PeriodicDhikrMinutes = Math.Max(15, Math.Min(180, n)); }
                    else if (k == "PeriodicDhikrEnabled") { bool b; if (bool.TryParse(v, out b)) s.PeriodicDhikrEnabled = b; }
                    else if (k == "FloatingEnabled") { bool b; if (bool.TryParse(v, out b)) s.FloatingEnabled = b; }
                    else if (k == "FloatingOpacity") { double d; if (double.TryParse(v, System.Globalization.NumberStyles.Any, System.Globalization.CultureInfo.InvariantCulture, out d)) s.FloatingOpacity = Math.Max(0.4, Math.Min(1.0, d)); }
                    else if (k == "Muted") { bool b; if (bool.TryParse(v, out b)) s.Muted = b; }
                }
            }
            catch { }
            return s;
        }

        public void Save()
        {
            try
            {
                StringBuilder sb = new StringBuilder();
                sb.AppendLine("CityId=" + CityId);
                sb.AppendLine("Method=" + Method.ToString());
                sb.AppendLine("AsrMadhhab=" + AsrMadhhab.ToString());
                sb.AppendLine("PreAdhanMinutes=" + PreAdhanMinutes);
                sb.AppendLine("PeriodicDhikrMinutes=" + PeriodicDhikrMinutes);
                sb.AppendLine("PeriodicDhikrEnabled=" + PeriodicDhikrEnabled);
                sb.AppendLine("FloatingEnabled=" + FloatingEnabled);
                sb.AppendLine("FloatingOpacity=" + FloatingOpacity.ToString(System.Globalization.CultureInfo.InvariantCulture));
                sb.AppendLine("Muted=" + Muted);
                File.WriteAllText(SettingsPath(), sb.ToString(), Encoding.UTF8);
            }
            catch { }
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

        public static readonly string[] PeriodicAdhkar = new string[]
        {
            "أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه",
            "اللهم صلِّ وسلِّم وبارك على نبينا محمد ﷺ",
            "سبحان الله وبحمده، سبحان الله العظيم",
            "لا حول ولا قوة إلا بالله العلي العظيم",
            "لا إله إلا الله وحده لا شريك له، له الملك وله الحمد وهو على كل شيء قدير",
            "اللهم إنك عفوٌ تحب العفو فاعفُ عنّا"
        };

        public static List<DhikrEntry> CreateAdhkarList()
        {
            return new List<DhikrEntry>
            {
                new DhikrEntry("أذكار الصباح", "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.", 1),
                new DhikrEntry("أذكار الصباح", "رَضِيتُ بِاللَّهِ رَبًّا، وَبِالإِسْلاَمِ دِينًا، وَبِمُحَمَّدٍ ﷺ نَبِيًّا.", 3),
                new DhikrEntry("أذكار الصباح", "بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.", 3),
                new DhikrEntry("أذكار الصباح", "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.", 100),
                new DhikrEntry("أذكار المساء", "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ.", 1),
                new DhikrEntry("أذكار المساء", "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.", 3),
                new DhikrEntry("أذكار المساء", "حَسْبِيَ اللَّهُ لاَ إِلَهَ إِلاَّ هُوَ عَلَيْهِ تَوَكَّلْتُ وَهُوَ رَبُّ الْعَرْشِ الْعَظِيمِ.", 7),
                new DhikrEntry("أذكار النوم", "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا.", 1),
                new DhikrEntry("أذكار النوم", "اللَّهُمَّ قِنِي عَذَابَكَ يَوْمَ تَبْعَثُ عِبَادَكَ.", 3),
                new DhikrEntry("أذكار النوم", "سُبْحَانَ اللَّهِ (33)، الْحَمْدُ لِلَّهِ (33)، اللَّهُ أَكْبَرُ (34).", 3),
                new DhikrEntry("بعد الصلاة", "أَسْتَغْفِرُ اللَّهَ (ثلاثاً)، اللَّهُمَّ أَنْتَ السَّلاَمُ وَمِنْكَ السَّلاَمُ، تَبَارَكْتَ يَا ذَا الْجَلاَلِ وَالإِكْرَامِ.", 1),
                new DhikrEntry("بعد الصلاة", "سُبْحَانَ اللَّهِ.", 33),
                new DhikrEntry("بعد الصلاة", "الْحَمْدُ لِلَّهِ.", 33),
                new DhikrEntry("بعد الصلاة", "اللَّهُ أَكْبَرُ.", 33)
            };
        }

        public static CityInfo FindCity(string id)
        {
            foreach (CityInfo c in Cities)
            {
                if (c.Id == id) return c;
            }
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

    internal static class PrayerCalc
    {
        public static DailySchedule Calculate(DateTime date, CityInfo city, CalcMethod method, Madhhab madhhab)
        {
            DateTime baseDate = new DateTime(date.Year, date.Month, date.Day);
            double jd = JulianDate(baseDate.Year, baseDate.Month, baseDate.Day) - city.Lon / (15.0 * 24.0);

            double fajrAngle = 19.5;
            double ishaAngle = 17.5;
            int ishaMinAfterMaghrib = 0;

            if (method == CalcMethod.Egyptian) { fajrAngle = 19.5; ishaAngle = 17.5; }
            else if (method == CalcMethod.UmmAlQura) { fajrAngle = 18.5; ishaMinAfterMaghrib = 90; }
            else if (method == CalcMethod.MWL) { fajrAngle = 18.0; ishaAngle = 17.0; }
            else if (method == CalcMethod.Karachi) { fajrAngle = 18.0; ishaAngle = 18.0; }
            else if (method == CalcMethod.ISNA) { fajrAngle = 15.0; ishaAngle = 15.0; }
            else if (method == CalcMethod.Kuwait) { fajrAngle = 18.0; ishaAngle = 17.5; }
            else if (method == CalcMethod.Qatar) { fajrAngle = 18.0; ishaMinAfterMaghrib = 90; }

            double tFajr = 5.0 / 24.0;
            double tSunrise = 6.0 / 24.0;
            double tDhuhr = 12.0 / 24.0;
            double tAsr = 15.0 / 24.0;
            double tSunset = 18.0 / 24.0;
            double tIsha = 19.0 / 24.0;

            double asrFactor = madhhab == Madhhab.Hanafi ? 2.0 : 1.0;

            for (int i = 0; i < 2; i++)
            {
                double fH = SunAngleTime(jd, city.Lat, fajrAngle, tFajr, true);
                double srH = SunAngleTime(jd, city.Lat, 0.833, tSunrise, true);
                double dH = MidDay(jd, tDhuhr);
                double aH = AsrTime(jd, city.Lat, asrFactor, tAsr);
                double ssH = SunAngleTime(jd, city.Lat, 0.833, tSunset, false);
                double iH = ishaMinAfterMaghrib > 0
                    ? ssH + (ishaMinAfterMaghrib / 60.0)
                    : SunAngleTime(jd, city.Lat, ishaAngle, tIsha, false);

                tFajr = fH / 24.0;
                tSunrise = srH / 24.0;
                tDhuhr = dH / 24.0;
                tAsr = aH / 24.0;
                tSunset = ssH / 24.0;
                tIsha = iH / 24.0;
            }

            double tzAdj = city.Tz - city.Lon / 15.0;
            DailySchedule s = new DailySchedule();
            s.Date = baseDate;
            s.Fajr = HoursToDate(baseDate, tFajr * 24.0 + tzAdj);
            s.Sunrise = HoursToDate(baseDate, tSunrise * 24.0 + tzAdj);
            s.Dhuhr = HoursToDate(baseDate, tDhuhr * 24.0 + tzAdj);
            s.Asr = HoursToDate(baseDate, tAsr * 24.0 + tzAdj);
            s.Maghrib = HoursToDate(baseDate, tSunset * 24.0 + tzAdj);
            s.Isha = HoursToDate(baseDate, tIsha * 24.0 + tzAdj);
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

        private static NextPrayerResult BuildNext(PrayerId prayer, DateTime nextTime, DateTime prevTime, DateTime now)
        {
            TimeSpan rem = nextTime - now;
            if (rem < TimeSpan.Zero) rem = TimeSpan.Zero;
            double total = (nextTime - prevTime).TotalSeconds;
            double elapsed = (now - prevTime).TotalSeconds;
            double progress = total > 0 ? Math.Max(0.0, Math.Min(1.0, elapsed / total)) : 0.0;
            NextPrayerResult r = new NextPrayerResult();
            r.Prayer = prayer;
            r.Time = nextTime;
            r.PreviousTime = prevTime;
            r.Remaining = rem;
            r.Progress = progress;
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
            double g = FixAngle(357.529 + 0.98560028 * d);
            double q = FixAngle(280.459 + 0.98564736 * d);
            double l = FixAngle(q + 1.915 * SinD(g) + 0.020 * SinD(2 * g));
            double e = 23.439 - 0.00000036 * d;
            double ra = Atan2D(CosD(e) * SinD(l), CosD(l)) / 15.0;
            eqt = q / 15.0 - FixHour(ra);
            decl = AsinD(SinD(e) * SinD(l));
        }

        private static double MidDay(double jd, double frac)
        {
            double decl, eqt;
            SunPos(jd + frac, out decl, out eqt);
            return FixHour(12.0 - eqt);
        }

        private static double SunAngleTime(double jd, double lat, double angle, double frac, bool ccw)
        {
            double decl, eqt;
            SunPos(jd + frac, out decl, out eqt);
            double noon = MidDay(jd, frac);
            double cosH = (-SinD(angle) - SinD(decl) * SinD(lat)) / (CosD(decl) * CosD(lat));
            if (cosH > 1.0) cosH = 1.0;
            if (cosH < -1.0) cosH = -1.0;
            double t = AcosD(cosH) / 15.0;
            return noon + (ccw ? -t : t);
        }

        private static double AsrTime(double jd, double lat, double factor, double frac)
        {
            double decl, eqt;
            SunPos(jd + frac, out decl, out eqt);
            double angle = -AcotD(factor + TanD(Math.Abs(lat - decl)));
            return SunAngleTime(jd, lat, angle, frac, false);
        }

        private static DateTime HoursToDate(DateTime baseDate, double hours)
        {
            double norm = FixHour(hours);
            int totalMin = (int)Math.Round(norm * 60.0);
            int h = (totalMin / 60) % 24;
            int m = totalMin % 60;
            return new DateTime(baseDate.Year, baseDate.Month, baseDate.Day, h, m, 0);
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
        private static double FixAngle(double a) { return Fix(a, 360.0); }
        private static double FixHour(double h) { return Fix(h, 24.0); }
        private static double Fix(double a, double b)
        {
            double r = a - b * Math.Floor(a / b);
            return r < 0 ? r + b : r;
        }

        public static string FormatArabicTime(DateTime dt)
        {
            bool pm = dt.Hour >= 12;
            int h12 = dt.Hour % 12;
            if (h12 == 0) h12 = 12;
            return string.Format("{0:00}:{1:00} {2}", h12, dt.Minute, pm ? "م" : "ص");
        }

        public static string FormatCountdown(TimeSpan ts)
        {
            int total = (int)Math.Max(0, ts.TotalSeconds);
            int h = total / 3600;
            int m = (total % 3600) / 60;
            int s = total % 60;
            return string.Format("{0:00}:{1:00}:{2:00}", h, m, s);
        }
    }

    internal static class GitHubUpdater
    {
        public class UpdateInfo
        {
            public bool HasUpdate;
            public string LatestTag;
            public string DownloadUrl;
            public string Notes;
            public string Error;
        }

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
                    string json = wc.DownloadString(url);

                    JavaScriptSerializer ser = new JavaScriptSerializer();
                    Dictionary<string, object> obj = ser.Deserialize<Dictionary<string, object>>(json);
                    if (obj == null) return info;

                    string tag = obj.ContainsKey("tag_name") && obj["tag_name"] != null ? obj["tag_name"].ToString() : "";
                    string htmlUrl = obj.ContainsKey("html_url") && obj["html_url"] != null ? obj["html_url"].ToString() : "";
                    string body = obj.ContainsKey("body") && obj["body"] != null ? obj["body"].ToString() : "";

                    string bestAsset = htmlUrl;
                    if (obj.ContainsKey("assets") && obj["assets"] is object[])
                    {
                        object[] assets = (object[])obj["assets"];
                        foreach (object item in assets)
                        {
                            Dictionary<string, object> a = item as Dictionary<string, object>;
                            if (a == null) continue;
                            string name = a.ContainsKey("name") && a["name"] != null ? a["name"].ToString().ToLowerInvariant() : "";
                            string dl = a.ContainsKey("browser_download_url") && a["browser_download_url"] != null ? a["browser_download_url"].ToString() : "";
                            if (name.Contains("32bit") && name.EndsWith(".exe"))
                            {
                                bestAsset = dl;
                                break;
                            }
                        }
                    }

                    info.LatestTag = tag;
                    info.DownloadUrl = bestAsset;
                    info.Notes = body;
                    info.HasUpdate = IsNewer(AppMeta.CurrentVersion, tag);
                }
            }
            catch (Exception ex)
            {
                info.Error = ex.Message;
            }
            return info;
        }

        private static bool IsNewer(string current, string candidate)
        {
            int[] a = ParseVer(current);
            int[] b = ParseVer(candidate);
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
            for (int i = 0; i < parts.Length; i++)
            {
                int n;
                if (!int.TryParse(parts[i], out n)) return null;
                nums[i] = n;
            }
            return nums;
        }
    }

    internal class FloatingClockForm : Form
    {
        private const int WM_NCLBUTTONDOWN = 0xA1;
        private const int HT_CAPTION = 0x2;

        [DllImport("user32.dll")]
        private static extern bool ReleaseCapture();
        [DllImport("user32.dll")]
        private static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);

        private readonly Label _lblPrayer;
        private readonly Label _lblTime;
        private Color _borderColor = Color.FromArgb(20, 184, 166);
        private readonly Action _onOpenMain;
        private readonly Action _onHide;

        public FloatingClockForm(Action onOpenMain, Action onHide)
        {
            _onOpenMain = onOpenMain;
            _onHide = onHide;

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
            _lblPrayer.Font = new Font("Segoe UI", 8.5f, FontStyle.Regular);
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
            menu.Items.Add("فتح نافذة سكينة", null, delegate { _onOpenMain(); });
            menu.Items.Add("إخفاء الزر العائم", null, delegate { _onHide(); });
            ContextMenuStrip = menu;

            MouseDown += HandleDrag;
            _lblPrayer.MouseDown += HandleDrag;
            _lblTime.MouseDown += HandleDrag;

            DoubleClick += delegate { _onOpenMain(); };
            _lblPrayer.DoubleClick += delegate { _onOpenMain(); };
            _lblTime.DoubleClick += delegate { _onOpenMain(); };

            ApplyRoundedRegion();
        }

        private void ApplyRoundedRegion()
        {
            using (GraphicsPath path = RoundedRect(new Rectangle(0, 0, Width, Height), 26))
            {
                Region = new Region(path);
            }
        }

        private static GraphicsPath RoundedRect(Rectangle bounds, int radius)
        {
            int d = radius * 2;
            GraphicsPath path = new GraphicsPath();
            path.AddArc(bounds.X, bounds.Y, d, d, 180, 90);
            path.AddArc(bounds.Right - d, bounds.Y, d, d, 270, 90);
            path.AddArc(bounds.Right - d, bounds.Bottom - d, d, d, 0, 90);
            path.AddArc(bounds.X, bounds.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            base.OnPaint(e);
            e.Graphics.SmoothingMode = SmoothingMode.AntiAlias;
            using (GraphicsPath path = RoundedRect(new Rectangle(1, 1, Width - 3, Height - 3), 25))
            using (Pen pen = new Pen(_borderColor, 2.5f))
            {
                e.Graphics.DrawPath(pen, path);
            }
        }

        private void HandleDrag(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left)
            {
                ReleaseCapture();
                SendMessage(Handle, WM_NCLBUTTONDOWN, HT_CAPTION, 0);
            }
        }

        public void UpdateDisplay(string prayerName, string countdown, double opacity, bool urgent)
        {
            _lblPrayer.Text = prayerName + " بعد";
            _lblTime.Text = countdown;
            Opacity = Math.Max(0.4, Math.Min(1.0, opacity));
            Color nextBorder = urgent ? Color.FromArgb(245, 158, 11) : Color.FromArgb(20, 184, 166);
            if (_borderColor != nextBorder)
            {
                _borderColor = nextBorder;
                Invalidate();
            }
        }
    }

    internal class MainForm : Form
    {
        private UserSettings _settings;
        private DailySchedule _today;
        private DailySchedule _tomorrow;
        private DailySchedule _yesterday;
        private NextPrayerResult _next;

        private readonly List<DhikrEntry> _adhkar;
        private readonly NotifyIcon _tray;
        private readonly FloatingClockForm _floating;
        private readonly System.Windows.Forms.Timer _tickTimer;

        private Panel _updateBar;
        private Label _lblUpdateBar;
        private string _latestDownloadUrl = "";

        private Label _lblHeroCity;
        private Label _lblHeroPrayer;
        private Label _lblHeroTime;
        private Label _lblHeroCountdown;
        private ProgressBar _heroProgress;
        private Button _btnMute;
        private ListView _lvPrayers;

        private ComboBox _cmbDhikrCat;
        private FlowLayoutPanel _adhkarPanel;

        private ComboBox _cmbCity;
        private ComboBox _cmbMethod;
        private ComboBox _cmbMadhhab;
        private CheckBox _chkFloating;
        private TrackBar _trkOpacity;
        private CheckBox _chkPeriodicDhikr;
        private NumericUpDown _numPreAdhan;
        private NumericUpDown _numDhikrMin;
        private Label _lblUpdateStatus;

        private DateTime _lastPeriodicDhikr = DateTime.Now;
        private int _dhikrIdx = 0;
        private string _lastAlertKey = "";
        private bool _allowClose = false;
        private DateTime _lastUpdateCheck = DateTime.MinValue;
        private PrayerId _lastListPrayer = (PrayerId)(-1);
        private DateTime _lastListDate = DateTime.MinValue;
        private string _lastListCityId = "";
        private CalcMethod _lastListMethod = (CalcMethod)(-1);
        private Madhhab _lastListMadhhab = (Madhhab)(-1);

        public MainForm()
        {
            _settings = UserSettings.Load();
            _adhkar = Catalog.CreateAdhkarList();

            Text = "سكينة — منبه الأذان والأذكار (v" + AppMeta.CurrentVersion + ")";
            Size = new Size(460, 620);
            MinimumSize = new Size(420, 540);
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
            trayMenu.Items.Add("إظهار / إخفاء الزر العائم", null, delegate { ToggleFloating(); });
            trayMenu.Items.Add("تذكير ذكر الآن", null, delegate { TriggerGentleDhikr(); });
            trayMenu.Items.Add("فحص التحديثات", null, delegate { CheckUpdatesAsync(false); });
            trayMenu.Items.Add(new ToolStripSeparator());
            trayMenu.Items.Add("إغلاق نهائي", null, delegate { _allowClose = true; Close(); });
            _tray.ContextMenuStrip = trayMenu;

            _floating = new FloatingClockForm(
                delegate { ShowMain(); },
                delegate { _settings.FloatingEnabled = false; _settings.Save(); _chkFloating.Checked = false; _floating.Hide(); });

            BuildUi();
            Recalculate();
            RefreshUi();

            if (_settings.FloatingEnabled) _floating.Show();

            _tickTimer = new System.Windows.Forms.Timer();
            _tickTimer.Interval = 1000;
            _tickTimer.Tick += OnTick;
            _tickTimer.Start();

            Shown += delegate { CheckUpdatesAsync(true); };
        }

        private void BuildUi()
        {
            _updateBar = new Panel();
            _updateBar.Dock = DockStyle.Top;
            _updateBar.Height = 44;
            _updateBar.BackColor = Color.FromArgb(204, 251, 241);
            _updateBar.Visible = false;
            _updateBar.Padding = new Padding(10, 6, 10, 6);

            Button btnDlUpdate = new Button();
            btnDlUpdate.Text = "تحميل التحديث";
            btnDlUpdate.Dock = DockStyle.Left;
            btnDlUpdate.Width = 105;
            btnDlUpdate.BackColor = Color.FromArgb(15, 118, 110);
            btnDlUpdate.ForeColor = Color.White;
            btnDlUpdate.FlatStyle = FlatStyle.Flat;
            btnDlUpdate.Click += delegate
            {
                if (!string.IsNullOrEmpty(_latestDownloadUrl))
                {
                    try { Process.Start(_latestDownloadUrl); } catch { }
                }
            };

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

            TabPage tabPrayers = new TabPage("المواقيت");
            TabPage tabAdhkar = new TabPage("الأذكار");
            TabPage tabSettings = new TabPage("الإعدادات والتحديثات");

            BuildPrayersTab(tabPrayers);
            BuildAdhkarTab(tabAdhkar);
            BuildSettingsTab(tabSettings);

            tabs.TabPages.Add(tabPrayers);
            tabs.TabPages.Add(tabAdhkar);
            tabs.TabPages.Add(tabSettings);

            Controls.Add(tabs);
            Controls.Add(_updateBar);
        }

        private void BuildPrayersTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(12);

            Panel hero = new Panel();
            hero.Dock = DockStyle.Top;
            hero.Height = 152;
            hero.BackColor = Color.FromArgb(15, 118, 110);
            hero.Padding = new Padding(14);

            _lblHeroCity = new Label();
            _lblHeroCity.ForeColor = Color.FromArgb(204, 251, 241);
            _lblHeroCity.Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
            _lblHeroCity.Location = new Point(150, 12);
            _lblHeroCity.Size = new Size(240, 22);
            _lblHeroCity.TextAlign = ContentAlignment.MiddleRight;

            _btnMute = new Button();
            _btnMute.Text = _settings.Muted ? "مكتوم مؤقتاً" : "الأذان مفعل";
            _btnMute.BackColor = Color.FromArgb(19, 78, 74);
            _btnMute.ForeColor = Color.White;
            _btnMute.FlatStyle = FlatStyle.Flat;
            _btnMute.FlatAppearance.BorderSize = 0;
            _btnMute.Location = new Point(14, 10);
            _btnMute.Size = new Size(105, 28);
            _btnMute.Click += delegate
            {
                _settings.Muted = !_settings.Muted;
                _settings.Save();
                _btnMute.Text = _settings.Muted ? "مكتوم مؤقتاً" : "الأذان مفعل";
            };

            _lblHeroPrayer = new Label();
            _lblHeroPrayer.ForeColor = Color.White;
            _lblHeroPrayer.Font = new Font("Segoe UI", 22f, FontStyle.Bold);
            _lblHeroPrayer.Location = new Point(210, 44);
            _lblHeroPrayer.Size = new Size(180, 44);
            _lblHeroPrayer.TextAlign = ContentAlignment.MiddleRight;

            _lblHeroTime = new Label();
            _lblHeroTime.ForeColor = Color.FromArgb(204, 251, 241);
            _lblHeroTime.Font = new Font("Segoe UI", 10f);
            _lblHeroTime.Location = new Point(210, 90);
            _lblHeroTime.Size = new Size(180, 22);
            _lblHeroTime.TextAlign = ContentAlignment.MiddleRight;

            _lblHeroCountdown = new Label();
            _lblHeroCountdown.ForeColor = Color.White;
            _lblHeroCountdown.Font = new Font("Consolas", 20f, FontStyle.Bold);
            _lblHeroCountdown.Location = new Point(14, 54);
            _lblHeroCountdown.Size = new Size(175, 42);
            _lblHeroCountdown.TextAlign = ContentAlignment.MiddleLeft;

            _heroProgress = new ProgressBar();
            _heroProgress.Location = new Point(14, 124);
            _heroProgress.Size = new Size(376, 10);
            _heroProgress.Maximum = 100;

            hero.Controls.Add(_lblHeroCity);
            hero.Controls.Add(_btnMute);
            hero.Controls.Add(_lblHeroPrayer);
            hero.Controls.Add(_lblHeroTime);
            hero.Controls.Add(_lblHeroCountdown);
            hero.Controls.Add(_heroProgress);

            Panel quickRow = new Panel();
            quickRow.Dock = DockStyle.Top;
            quickRow.Height = 46;
            quickRow.Padding = new Padding(0, 8, 0, 4);

            Button btnDhikrNow = new Button();
            btnDhikrNow.Text = "ذكر سريع الآن";
            btnDhikrNow.Dock = DockStyle.Right;
            btnDhikrNow.Width = 185;
            btnDhikrNow.Click += delegate { TriggerGentleDhikr(); };

            Button btnToggleFloat = new Button();
            btnToggleFloat.Text = "إظهار / إخفاء الزر العائم";
            btnToggleFloat.Dock = DockStyle.Left;
            btnToggleFloat.Width = 185;
            btnToggleFloat.Click += delegate { ToggleFloating(); };

            quickRow.Controls.Add(btnDhikrNow);
            quickRow.Controls.Add(btnToggleFloat);

            _lvPrayers = new ListView();
            _lvPrayers.Dock = DockStyle.Fill;
            _lvPrayers.View = View.Details;
            _lvPrayers.FullRowSelect = true;
            _lvPrayers.GridLines = true;
            _lvPrayers.HeaderStyle = ColumnHeaderStyle.Nonclickable;
            _lvPrayers.RightToLeft = RightToLeft.Yes;
            _lvPrayers.RightToLeftLayout = true;
            _lvPrayers.Font = new Font("Segoe UI", 10.5f);
            _lvPrayers.Columns.Add("الصلاة", 150);
            _lvPrayers.Columns.Add("الموعد", 120);
            _lvPrayers.Columns.Add("الحالة", 110);

            page.Controls.Add(_lvPrayers);
            page.Controls.Add(quickRow);
            page.Controls.Add(hero);
        }

        private void BuildAdhkarTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.Padding = new Padding(10);

            Panel topBar = new Panel();
            topBar.Dock = DockStyle.Top;
            topBar.Height = 40;

            _cmbDhikrCat = new ComboBox();
            _cmbDhikrCat.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbDhikrCat.Items.AddRange(new object[] { "أذكار الصباح", "أذكار المساء", "أذكار النوم", "بعد الصلاة" });
            _cmbDhikrCat.SelectedIndex = 0;
            _cmbDhikrCat.Dock = DockStyle.Right;
            _cmbDhikrCat.Width = 220;
            _cmbDhikrCat.SelectedIndexChanged += delegate { RenderAdhkar(); };

            Button btnReset = new Button();
            btnReset.Text = "إعادة العداد";
            btnReset.Dock = DockStyle.Left;
            btnReset.Width = 110;
            btnReset.Click += delegate
            {
                string cat = _cmbDhikrCat.SelectedItem.ToString();
                foreach (DhikrEntry d in _adhkar)
                {
                    if (d.Category == cat) d.Remaining = d.Target;
                }
                RenderAdhkar();
            };

            topBar.Controls.Add(_cmbDhikrCat);
            topBar.Controls.Add(btnReset);

            _adhkarPanel = new FlowLayoutPanel();
            _adhkarPanel.Dock = DockStyle.Fill;
            _adhkarPanel.AutoScroll = true;
            _adhkarPanel.FlowDirection = FlowDirection.TopDown;
            _adhkarPanel.WrapContents = false;

            page.Controls.Add(_adhkarPanel);
            page.Controls.Add(topBar);
            RenderAdhkar();
        }

        private void RenderAdhkar()
        {
            _adhkarPanel.Controls.Clear();
            string cat = _cmbDhikrCat.SelectedItem.ToString();
            foreach (DhikrEntry item in _adhkar)
            {
                if (item.Category != cat) continue;
                DhikrEntry current = item;
                bool done = current.Remaining == 0;

                Button card = new Button();
                card.Width = 380;
                card.Height = 96;
                card.TextAlign = ContentAlignment.MiddleRight;
                card.FlatStyle = FlatStyle.Flat;
                card.BackColor = done ? Color.FromArgb(220, 252, 231) : Color.White;
                card.ForeColor = Color.FromArgb(15, 23, 42);
                card.FlatAppearance.BorderColor = done ? Color.FromArgb(22, 163, 74) : Color.FromArgb(203, 213, 225);
                card.Font = new Font("Segoe UI", 9.5f);
                string badge = done ? "[تم بحمد الله ✓]" : string.Format("[المتبقي: {0} / {1}]", current.Remaining, current.Target);
                card.Text = current.Text + Environment.NewLine + badge;
                card.Margin = new Padding(0, 4, 0, 6);
                card.Click += delegate
                {
                    current.Remaining = current.Remaining > 0 ? current.Remaining - 1 : current.Target;
                    RenderAdhkar();
                };
                _adhkarPanel.Controls.Add(card);
            }
        }

        private void BuildSettingsTab(TabPage page)
        {
            page.BackColor = Color.FromArgb(248, 250, 252);
            page.AutoScroll = true;
            page.Padding = new Padding(12);

            int y = 12;

            AddLabel(page, "المدينة:", y);
            _cmbCity = new ComboBox();
            _cmbCity.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbCity.Location = new Point(16, y + 22);
            _cmbCity.Width = 370;
            foreach (CityInfo c in Catalog.Cities) _cmbCity.Items.Add(c);
            _cmbCity.SelectedItem = Catalog.FindCity(_settings.CityId);
            _cmbCity.SelectedIndexChanged += delegate
            {
                CityInfo c = _cmbCity.SelectedItem as CityInfo;
                if (c == null) return;
                _settings.CityId = c.Id;
                _settings.Method = c.DefaultMethod;
                _cmbMethod.SelectedIndex = (int)_settings.Method;
                _settings.Save();
                Recalculate();
                RefreshUi();
            };
            page.Controls.Add(_cmbCity);
            y += 58;

            AddLabel(page, "طريقة الحساب:", y);
            _cmbMethod = new ComboBox();
            _cmbMethod.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbMethod.Location = new Point(16, y + 22);
            _cmbMethod.Width = 370;
            foreach (CalcMethod m in Enum.GetValues(typeof(CalcMethod))) _cmbMethod.Items.Add(Catalog.MethodArabicName(m));
            _cmbMethod.SelectedIndex = (int)_settings.Method;
            _cmbMethod.SelectedIndexChanged += delegate
            {
                _settings.Method = (CalcMethod)_cmbMethod.SelectedIndex;
                _settings.Save();
                Recalculate();
                RefreshUi();
            };
            page.Controls.Add(_cmbMethod);
            y += 58;

            AddLabel(page, "مذهب العصر:", y);
            _cmbMadhhab = new ComboBox();
            _cmbMadhhab.DropDownStyle = ComboBoxStyle.DropDownList;
            _cmbMadhhab.Location = new Point(16, y + 22);
            _cmbMadhhab.Width = 370;
            _cmbMadhhab.Items.Add("الجمهور (الشافعي / المالكي / الحنبلي)");
            _cmbMadhhab.Items.Add("الحنفي");
            _cmbMadhhab.SelectedIndex = (int)_settings.AsrMadhhab;
            _cmbMadhhab.SelectedIndexChanged += delegate
            {
                _settings.AsrMadhhab = (Madhhab)_cmbMadhhab.SelectedIndex;
                _settings.Save();
                Recalculate();
                RefreshUi();
            };
            page.Controls.Add(_cmbMadhhab);
            y += 58;

            _chkFloating = new CheckBox();
            _chkFloating.Text = "إظهار الزر العائم (الساعة المصغرة) فوق جميع النوافذ";
            _chkFloating.Checked = _settings.FloatingEnabled;
            _chkFloating.Location = new Point(16, y);
            _chkFloating.Width = 370;
            _chkFloating.CheckedChanged += delegate
            {
                _settings.FloatingEnabled = _chkFloating.Checked;
                _settings.Save();
                if (_settings.FloatingEnabled) _floating.Show(); else _floating.Hide();
            };
            page.Controls.Add(_chkFloating);
            y += 30;

            AddLabel(page, "شفافية الزر العائم:", y);
            _trkOpacity = new TrackBar();
            _trkOpacity.Minimum = 40;
            _trkOpacity.Maximum = 100;
            _trkOpacity.Value = (int)Math.Round(_settings.FloatingOpacity * 100);
            _trkOpacity.TickFrequency = 10;
            _trkOpacity.Location = new Point(16, y + 20);
            _trkOpacity.Width = 370;
            _trkOpacity.Scroll += delegate
            {
                _settings.FloatingOpacity = _trkOpacity.Value / 100.0;
                _settings.Save();
                RefreshUi();
            };
            page.Controls.Add(_trkOpacity);
            y += 72;

            AddLabel(page, "تنبيه قبل الأذان (دقائق):", y);
            _numPreAdhan = new NumericUpDown();
            _numPreAdhan.Minimum = 0;
            _numPreAdhan.Maximum = 30;
            _numPreAdhan.Value = _settings.PreAdhanMinutes;
            _numPreAdhan.Location = new Point(16, y);
            _numPreAdhan.Width = 80;
            _numPreAdhan.ValueChanged += delegate { _settings.PreAdhanMinutes = (int)_numPreAdhan.Value; _settings.Save(); };
            page.Controls.Add(_numPreAdhan);
            y += 34;

            _chkPeriodicDhikr = new CheckBox();
            _chkPeriodicDhikr.Text = "تذكير دوري خفيف بالأذكار كل (دقائق):";
            _chkPeriodicDhikr.Checked = _settings.PeriodicDhikrEnabled;
            _chkPeriodicDhikr.Location = new Point(110, y);
            _chkPeriodicDhikr.Width = 276;
            _chkPeriodicDhikr.CheckedChanged += delegate { _settings.PeriodicDhikrEnabled = _chkPeriodicDhikr.Checked; _settings.Save(); };
            page.Controls.Add(_chkPeriodicDhikr);

            _numDhikrMin = new NumericUpDown();
            _numDhikrMin.Minimum = 15;
            _numDhikrMin.Maximum = 180;
            _numDhikrMin.Value = _settings.PeriodicDhikrMinutes;
            _numDhikrMin.Location = new Point(16, y);
            _numDhikrMin.Width = 80;
            _numDhikrMin.ValueChanged += delegate { _settings.PeriodicDhikrMinutes = (int)_numDhikrMin.Value; _settings.Save(); };
            page.Controls.Add(_numDhikrMin);
            y += 44;

            Button btnCheckUpdate = new Button();
            btnCheckUpdate.Text = "فحص التحديثات الآن (GitHub Releases — v" + AppMeta.CurrentVersion + ")";
            btnCheckUpdate.Location = new Point(16, y);
            btnCheckUpdate.Size = new Size(370, 34);
            btnCheckUpdate.BackColor = Color.FromArgb(15, 118, 110);
            btnCheckUpdate.ForeColor = Color.White;
            btnCheckUpdate.FlatStyle = FlatStyle.Flat;
            btnCheckUpdate.Click += delegate { CheckUpdatesAsync(false); };
            page.Controls.Add(btnCheckUpdate);
            y += 40;

            _lblUpdateStatus = new Label();
            _lblUpdateStatus.Location = new Point(16, y);
            _lblUpdateStatus.Size = new Size(370, 34);
            _lblUpdateStatus.ForeColor = Color.FromArgb(71, 85, 105);
            _lblUpdateStatus.Text = "التحديث الآلي مرتبط بـ " + AppMeta.GithubOwner + "/" + AppMeta.GithubRepo;
            page.Controls.Add(_lblUpdateStatus);
        }

        private static void AddLabel(Control parent, string text, int y)
        {
            Label lbl = new Label();
            lbl.Text = text;
            lbl.Location = new Point(16, y);
            lbl.Size = new Size(370, 20);
            lbl.Font = new Font("Segoe UI", 9f, FontStyle.Bold);
            parent.Controls.Add(lbl);
        }

        private void Recalculate()
        {
            DateTime now = DateTime.Now;
            CityInfo city = Catalog.FindCity(_settings.CityId);
            _today = PrayerCalc.Calculate(now, city, _settings.Method, _settings.AsrMadhhab);
            _tomorrow = PrayerCalc.Calculate(now.AddDays(1), city, _settings.Method, _settings.AsrMadhhab);
            _yesterday = PrayerCalc.Calculate(now.AddDays(-1), city, _settings.Method, _settings.AsrMadhhab);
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

            bool urgent = _next.Remaining.TotalMinutes < 10;
            _floating.UpdateDisplay(nextName, cd, _settings.FloatingOpacity, urgent);

            bool listChanged = _lastListPrayer != _next.Prayer ||
                _lastListDate != _today.Date ||
                _lastListCityId != _settings.CityId ||
                _lastListMethod != _settings.Method ||
                _lastListMadhhab != _settings.AsrMadhhab;

            if (listChanged)
            {
                _lastListPrayer = _next.Prayer;
                _lastListDate = _today.Date;
                _lastListCityId = _settings.CityId;
                _lastListMethod = _settings.Method;
                _lastListMadhhab = _settings.AsrMadhhab;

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
            bool isNext = id == _next.Prayer && id != PrayerId.Sunrise;
            ListViewItem item = new ListViewItem(Catalog.PrayerArabicName(id));
            item.SubItems.Add(PrayerCalc.FormatArabicTime(time));
            item.SubItems.Add(isNext ? "الصلاة القادمة" : (time < DateTime.Now ? "انتهى" : "قادم"));
            if (isNext)
            {
                item.BackColor = Color.FromArgb(204, 251, 241);
                item.Font = new Font("Segoe UI", 10.5f, FontStyle.Bold);
            }
            _lvPrayers.Items.Add(item);
        }

        private void OnTick(object sender, EventArgs e)
        {
            DateTime now = DateTime.Now;
            if (now.Day != _today.Date.Day)
            {
                Recalculate();
            }
            else
            {
                _next = PrayerCalc.NextPrayer(now, _today, _tomorrow, _yesterday);
            }

            RefreshUi();
            CheckAlerts(now);

            if ((now - _lastUpdateCheck).TotalHours >= 2)
            {
                CheckUpdatesAsync(true);
            }
        }

        private void CheckAlerts(DateTime now)
        {
            if (!_settings.Muted)
            {
                PrayerId[] ids = new PrayerId[] { PrayerId.Fajr, PrayerId.Dhuhr, PrayerId.Asr, PrayerId.Maghrib, PrayerId.Isha };
                DateTime[] times = new DateTime[] { _today.Fajr, _today.Dhuhr, _today.Asr, _today.Maghrib, _today.Isha };
                for (int i = 0; i < ids.Length; i++)
                {
                    double diff = (now - times[i]).TotalSeconds;
                    string key = times[i].ToString("yyyyMMddHHmm") + "_adhan";
                    if (diff >= 0 && diff <= 2 && _lastAlertKey != key)
                    {
                        _lastAlertKey = key;
                        SystemSounds.Exclamation.Play();
                        _tray.ShowBalloonTip(7000, "حان الآن موعد صلاة " + Catalog.PrayerArabicName(ids[i]), "حيّ على الصلاة — حيّ على الفلاح", ToolTipIcon.Info);
                    }

                    if (_settings.PreAdhanMinutes > 0)
                    {
                        DateTime pre = times[i].AddMinutes(-_settings.PreAdhanMinutes);
                        double preDiff = (now - pre).TotalSeconds;
                        string preKey = times[i].ToString("yyyyMMddHHmm") + "_pre";
                        if (preDiff >= 0 && preDiff <= 2 && _lastAlertKey != preKey)
                        {
                            _lastAlertKey = preKey;
                            SystemSounds.Asterisk.Play();
                            _tray.ShowBalloonTip(6000, "اقترب موعد صلاة " + Catalog.PrayerArabicName(ids[i]), "متبقي " + _settings.PreAdhanMinutes + " دقائق على الأذان", ToolTipIcon.Info);
                        }
                    }
                }
            }

            if (_settings.PeriodicDhikrEnabled && (now - _lastPeriodicDhikr).TotalMinutes >= _settings.PeriodicDhikrMinutes)
            {
                _lastPeriodicDhikr = now;
                TriggerGentleDhikr();
            }
        }

        private void TriggerGentleDhikr()
        {
            string text = Catalog.PeriodicAdhkar[_dhikrIdx % Catalog.PeriodicAdhkar.Length];
            _dhikrIdx++;
            if (!_settings.Muted) SystemSounds.Asterisk.Play();
            _tray.ShowBalloonTip(5000, "تذكير لطيف — سكينة", text, ToolTipIcon.None);
        }

        private void ToggleFloating()
        {
            _settings.FloatingEnabled = !_settings.FloatingEnabled;
            _settings.Save();
            _chkFloating.Checked = _settings.FloatingEnabled;
            if (_settings.FloatingEnabled) _floating.Show(); else _floating.Hide();
        }

        private void ShowMain()
        {
            Show();
            WindowState = FormWindowState.Normal;
            Activate();
        }

        private void CheckUpdatesAsync(bool silent)
        {
            _lastUpdateCheck = DateTime.Now;
            if (!silent && _lblUpdateStatus != null)
            {
                _lblUpdateStatus.Text = "جارٍ فحص التحديثات من GitHub Releases...";
            }

            ThreadPool.QueueUserWorkItem(delegate
            {
                GitHubUpdater.UpdateInfo info = GitHubUpdater.Check();
                try
                {
                    if (!IsHandleCreated || IsDisposed) return;
                    BeginInvoke((MethodInvoker)delegate
                    {
                        if (!string.IsNullOrEmpty(info.Error))
                        {
                            if (!silent) _lblUpdateStatus.Text = "تعذر الاتصال: " + info.Error;
                            return;
                        }
                        if (info.HasUpdate)
                        {
                            _latestDownloadUrl = info.DownloadUrl;
                            _lblUpdateBar.Text = "تحديث جديد متاح (" + info.LatestTag + ") — الإصدار الحالي v" + AppMeta.CurrentVersion;
                            _updateBar.Visible = true;
                            _lblUpdateStatus.Text = "يتوفر إصدار جديد: " + info.LatestTag;
                            _tray.ShowBalloonTip(6000, "تحديث جديد لتطبيق سكينة", "الإصدار " + info.LatestTag + " متاح الآن للتحميل", ToolTipIcon.Info);
                        }
                        else if (!silent)
                        {
                            _lblUpdateStatus.Text = "التطبيق محدّث على آخر إصدار (v" + AppMeta.CurrentVersion + ") ✓";
                        }
                    });
                }
                catch { }
            });
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (!_allowClose && e.CloseReason == CloseReason.UserClosing)
            {
                e.Cancel = true;
                Hide();
                _tray.ShowBalloonTip(3000, "سكينة يعمل في الخلفية", "التطبيق مستمر في شريط المهام مع الزر العائم", ToolTipIcon.None);
                return;
            }
            _tray.Visible = false;
            _tray.Dispose();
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
