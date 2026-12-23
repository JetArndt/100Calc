import java.util.Scanner;

class Calc {
    static double parse(String text) {
        if (!text.matches("[+-]?(\\d+\\.?\\d*|\\.\\d+)")) {
            return Double.NaN;
        }
        try {
            double value = Double.parseDouble(text);
            return Double.isFinite(value) ? value : Double.NaN;
        } catch (NumberFormatException e) {
            return Double.NaN;
        }
    }

    static double apply(double a, String op, double b) {
        switch (op) {
            case "+": return a + b;
            case "-": return a - b;
            case "*": return a * b;
            case "/": return b == 0 ? Double.NaN : a / b;
            case "^": return (Double.isNaN(a) || Double.isNaN(b) || (a < 0 && Math.floor(b) != b)) ? Double.NaN : Math.pow(a, b);
            default: return Double.NaN;
        }
    }

    public static void main(String[] args) {
        Scanner in = new Scanner(System.in);
        if (!in.hasNextLine()) {
            System.out.println("ERR");
            return;
        }
        String[] parts = in.nextLine().trim().split("\\s+");
        if (parts.length != 3) {
            System.out.println("ERR");
            return;
        }
        double value = apply(parse(parts[0]), parts[1], parse(parts[2]));
        if (Double.isFinite(value)) {
            System.out.println(value);
        } else System.out.println("ERR");
    }
}
