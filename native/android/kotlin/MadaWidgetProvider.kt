package com.lisan.lisan

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.SystemClock
import android.graphics.Typeface
import android.text.SpannableStringBuilder
import android.text.Spanned
import android.text.style.AbsoluteSizeSpan
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.util.Calendar

/**
 * ويدجيت Mada الشامل (4×2) بالإنجليزية وبدون حركة.
 * البيانات يرسلها التطبيق (Flutter) عبر home_widget، والويدجيت يعرضها،
 * و«Next» و«إجابة اللغز» يعملان مباشرة من الشاشة الرئيسية دون فتح التطبيق.
 */
class MadaWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_NEXT = "com.lisan.lisan.MADA_NEXT"
        const val ACTION_ANSWER = "com.lisan.lisan.MADA_ANSWER"

        fun refreshAll(context: Context) {
            val mgr = AppWidgetManager.getInstance(context)
            val data = HomeWidgetPlugin.getData(context)
            for (c in listOf(WordWidgetProvider::class.java, MadaWidgetProvider::class.java)) {
                mgr.getAppWidgetIds(ComponentName(context, c)).forEach { render(context, mgr, it, data) }
            }
        }

        private fun open(context: Context, path: String): PendingIntent =
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("mada://$path"))

        private fun broadcast(context: Context, action: String, code: Int, extra: Int = 0): PendingIntent {
            val i = Intent(context, MadaWidgetProvider::class.java).setAction(action).putExtra("v", extra)
            return PendingIntent.getBroadcast(context, code, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        }

        private fun greeting(): Pair<String, String> {
            val h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
            return when (h) {
                in 5..11 -> "Good" to "morning"
                in 12..16 -> "Good" to "afternoon"
                in 17..20 -> "Good" to "evening"
                else -> "Good" to "night"
            }
        }

        /** صورة الإيموجي المرسومة مسبقًا (أسرع من رسم خط الإيموجي في الشاشة الرئيسية) */
        private fun emojiRes(context: Context, e: String): Int {
            val parts = ArrayList<String>()
            var i = 0
            while (i < e.length) {
                val cp = e.codePointAt(i)
                if (cp != 0xFE0F && cp != 0x200D) parts.add(Integer.toHexString(cp))
                i += Character.charCount(cp)
            }
            val name = "mw_e_" + parts.joinToString("_")
            val id = context.resources.getIdentifier(name, "drawable", context.packageName)
            return if (id != 0) id else R.drawable.mw_i_planet
        }

        /**
         * التحديث الجزئي يغيّر النصوص والصور فوق الويدجيت المرسوم دون إعادة بنائه،
         * فلا يختفي الويدجيت لحظة عند الرجوع للشاشة الرئيسية.
         * الرسم الكامل فقط أول مرة لكل ويدجيت، وبعد إعادة تشغيل الهاتف أو تحديث التطبيق.
         */
        private fun apply(context: Context, mgr: AppWidgetManager, id: Int, v: RemoteViews) {
            val st = context.getSharedPreferences("mada_widget_state", Context.MODE_PRIVATE)
            val boot = System.currentTimeMillis() - SystemClock.elapsedRealtime()
            val installed = try {
                context.packageManager.getPackageInfo(context.packageName, 0).lastUpdateTime
            } catch (_: Exception) { 0L }
            val same = Math.abs(boot - st.getLong("boot", 0L)) < 15000 && st.getLong("installed", -1L) == installed
            val ids = if (same) st.getStringSet("ids", emptySet()) ?: emptySet() else emptySet()
            if (same && ids.contains(id.toString())) {
                try {
                    mgr.partiallyUpdateAppWidget(id, v)
                    return
                } catch (_: Exception) {}
            }
            mgr.updateAppWidget(id, v)
            st.edit()
                .putLong("boot", boot)
                .putLong("installed", installed)
                .putStringSet("ids", HashSet(ids).apply { add(id.toString()) })
                .apply()
        }

        /** حين يُحذف ويدجيت ننسى رقمه حتى يُرسم كاملًا إن أُعيد استعمال الرقم */
        fun forget(context: Context, removed: IntArray) {
            val st = context.getSharedPreferences("mada_widget_state", Context.MODE_PRIVATE)
            val ids = HashSet(st.getStringSet("ids", emptySet()) ?: emptySet())
            removed.forEach { ids.remove(it.toString()) }
            st.edit().putStringSet("ids", ids).apply()
        }

        /** نص بسطرين منسّقين داخل عنصر واحد (بدل ٣ عناصر) */
        private fun tile(value: String?, sub: String?, c1: Int, c2: Int): CharSequence {
            val a = value ?: ""
            val b = sub ?: ""
            val s = SpannableStringBuilder(a).append('\n').append(b)
            s.setSpan(StyleSpan(Typeface.BOLD), 0, a.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(AbsoluteSizeSpan(13, true), 0, a.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(ForegroundColorSpan(c1), 0, a.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(AbsoluteSizeSpan(10, true), a.length + 1, s.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            s.setSpan(ForegroundColorSpan(c2), a.length + 1, s.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
            return s
        }

        fun render(context: Context, mgr: AppWidgetManager, id: Int, d: SharedPreferences) {
            val v = RemoteViews(context.packageName, R.layout.mada_widget)

            // كلمة اليوم (قائمة كلمات + مؤشر، و«Next» يقلّب بينها)
            var word = d.getString("mw_word", "journey") ?: "journey"
            var ex = d.getString("mw_ex", "Learning English is a long journey.") ?: ""
            try {
                val arr = JSONArray(d.getString("mw_words", "[]"))
                if (arr.length() > 0) {
                    val i = d.getInt("mw_idx", 0) % arr.length()
                    val o = arr.getJSONObject(i)
                    word = o.optString("w", word)
                    ex = o.optString("ex", ex)
                }
            } catch (_: Exception) {}
            v.setTextViewText(R.id.mw_w, word)
            v.setTextViewText(R.id.mw_ex, ex)

            // كل خانة صغيرة عنصر نصي واحد بسطرين: القيمة (عريض) والوصف (أصغر)
            v.setTextViewText(R.id.mw_t_streak, tile(d.getString("mw_streak_v", "0 days"), d.getString("mw_streak_s", "Streak"), 0xFF7A2A10.toInt(), 0xFFA3401A.toInt()))
            v.setTextViewText(R.id.mw_t_journey, tile(d.getString("mw_journey_v", "0%"), d.getString("mw_journey_s", "My journey"), 0xFF064A3A.toInt(), 0xFF0B6B52.toInt()))
            v.setTextViewText(R.id.mw_t_tree, tile(d.getString("mw_tree_v", "Seed"), d.getString("mw_tree_s", "Your tree"), 0xFFFFFFFF.toInt(), 0xFFC7F0D2.toInt()))
            v.setTextViewText(R.id.mw_t_league, tile(d.getString("mw_league_v", "League"), d.getString("mw_league_s", "This week"), 0xFF0C447C.toInt(), 0xFF185FA5.toInt()))
            v.setTextViewText(R.id.mw_suhail, d.getString("mw_suhail", "Ready for a new word?"))

            // التحية تُحسب الآن حسب ساعة الهاتف
            val (g1, g2) = greeting()
            v.setTextViewText(R.id.mw_t_day, tile(g1, g2, 0xFFFFFFFF.toInt(), 0xFFFFFFFF.toInt()))

            // لغز اليوم: إجابتان (صورتان)، والضغط يُظهر النتيجة
            val state = d.getString("mw_riddle_state", "") ?: ""
            v.setTextViewText(R.id.mw_riddle_q, when (state) {
                "ok" -> "Correct! Well done"
                "no" -> "Not quite, try tomorrow"
                else -> d.getString("mw_riddle_q", "Riddle") ?: "Riddle"
            })
            v.setImageViewResource(R.id.mw_opt0, emojiRes(context, d.getString("mw_opt0", "🍌") ?: "🍌"))
            v.setImageViewResource(R.id.mw_opt1, emojiRes(context, d.getString("mw_opt1", "🥕") ?: "🥕"))

            // اللمسات
            v.setOnClickPendingIntent(R.id.mw_word, open(context, "word"))
            v.setOnClickPendingIntent(R.id.mw_speak, open(context, "speak"))
            v.setOnClickPendingIntent(R.id.mw_next, broadcast(context, ACTION_NEXT, 9100))
            v.setOnClickPendingIntent(R.id.mw_t_streak, open(context, "plan"))
            v.setOnClickPendingIntent(R.id.mw_t_journey, open(context, "journey"))
            v.setOnClickPendingIntent(R.id.mw_t_tree, open(context, "home"))
            v.setOnClickPendingIntent(R.id.mw_t_league, open(context, "league"))
            v.setOnClickPendingIntent(R.id.mw_suhail, open(context, "suhail"))
            v.setOnClickPendingIntent(R.id.mw_t_day, open(context, "plan"))
            v.setOnClickPendingIntent(R.id.mw_opt0, broadcast(context, ACTION_ANSWER, 9101, 0))
            v.setOnClickPendingIntent(R.id.mw_opt1, broadcast(context, ACTION_ANSWER, 9102, 1))

            apply(context, mgr, id, v)
        }
    }

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { render(context, appWidgetManager, it, widgetData) }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        forget(context, appWidgetIds)
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_NEXT -> {
                val d = HomeWidgetPlugin.getData(context)
                d.edit().putInt("mw_idx", d.getInt("mw_idx", 0) + 1).apply()
                refreshAll(context)
            }
            ACTION_ANSWER -> {
                val d = HomeWidgetPlugin.getData(context)
                if ((d.getString("mw_riddle_state", "") ?: "").isEmpty()) {
                    val pick = intent.getIntExtra("v", -1)
                    val right = d.getInt("mw_answer", 0)
                    d.edit().putString("mw_riddle_state", if (pick == right) "ok" else "no").apply()
                }
                refreshAll(context)
            }
            else -> super.onReceive(context, intent)
        }
    }
}
