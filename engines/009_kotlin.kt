import kotlin.math.floor
import kotlin.math.pow

val NUMBER = Regex("^[+-]?(\\d+\\.?\\d*|\\.\\d+)$")

fun parseNumber(text: String): Double? {
    if (!NUMBER.matches(text)) {
        return null
    }
    val value = text.toDoubleOrNull() ?: return null
    return if (value.isFinite()) value else null
}

fun calculate(a: Double, op: String, b: Double): Double? {
    val value = when (op) {
        "+" -> a + b
        "-" -> a - b
        "*" -> a * b
        "/" -> if (b == 0.0) return null else a / b
        "^" -> if (a < 0.0 && floor(b) != b) return null else a.pow(b)
        else -> return null
    }
    return if (value.isFinite()) value else null
}

fun main() {
    val parts = (readLine() ?: "").trim().split(Regex("\\s+"))
    if (parts.size != 3) {
        println("ERR")
        return
    }
    val a = parseNumber(parts[0])
    val b = parseNumber(parts[2])
    if (a == null || b == null) {
        println("ERR")
        return
    }
    val result = calculate(a, parts[1], b)
    if (result == null || !result.isFinite()) {
        println("ERR")
    } else {
        println(result)
    }
}
