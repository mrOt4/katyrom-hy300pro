package com.gathin.tvhome;

/** Vertical keystone correction for a tilt angle, as the stock firmware computes it
 *  (PhoneWindowManager.getPxPoint, values for the hy260 optics): project the picture through the tilted
 *  lens, take the largest 16:9 rectangle inside the trapezoid and undo the projection. */
final class KeystoneMath {
    private static final double W = 1280, H = 720, FOCAL = 1500;
    private static final double SX = Math.tan(Math.toRadians(29.1971)) * FOCAL;
    private static final double SY = Math.tan(Math.toRadians(17.3443)) * FOCAL;

    private KeystoneMath() {}

    /** @param degrees tilt as the sensor reports it
     *  @param margin picture size: inset of the whole picture, in thousandths
     *  @return {ltx, lty, rtx, rty, lbx, lby, rbx, rby}: inward offsets in thousandths */
    static int[] corners(int degrees, int margin) {
        double mx = margin * W / 1000, my = margin * H / 1000;
        // bottom left, bottom right, top left, top right
        double[][] p = {{mx, H - my}, {W - mx, H - my}, {mx, my}, {W - mx, my}};
        // height over width, in the units of the projected plane
        double ratio = (p[0][1] - p[2][1]) * SY / H / ((p[1][0] - p[0][0]) * SX / W);
        for (int i = 0; i < 4; i++) {
            p[i] = project((p[i][0] - W / 2) * SX / (W / 2), (p[i][1] - H / 2) * SY / (H / 2), degrees);
        }
        if (p[1][0] >= p[3][0]) {   // top edge is the narrow one
            double h = (p[3][0] - p[2][0]) * ratio;
            p[0] = new double[] {p[2][0], p[2][1] + h};
            p[1] = new double[] {p[3][0], p[3][1] + h};
        } else {
            double h = (p[1][0] - p[0][0]) * ratio;
            p[2] = new double[] {p[0][0], p[0][1] - h};
            p[3] = new double[] {p[1][0], p[1][1] - h};
        }
        double[][] px = new double[4][];
        for (int i = 0; i < 4; i++) {
            double[] q = project(p[i][0], p[i][1], -degrees);
            px[i] = new double[] {clamp((q[0] + SX) * W / (2 * SX), W), clamp((q[1] + SY) * H / (2 * SY), H)};
        }
        return new int[] {
                milli(px[2][0], W), milli(px[2][1], H),
                milli(W - px[3][0], W), milli(px[3][1], H),
                milli(px[0][0], W), milli(H - px[0][1], H),
                milli(W - px[1][0], W), milli(H - px[1][1], H)};
    }

    private static double[] project(double x, double y, double degrees) {
        double a = Math.toRadians(degrees), c = Math.cos(a), s = Math.sin(a);
        double ry = c * -y - s * FOCAL, rz = s * -y + c * FOCAL;
        return new double[] {-FOCAL * -x / rz, -FOCAL * ry / rz};
    }

    private static double clamp(double v, double size) {
        return Math.max(0, Math.min(size, v));
    }

    private static int milli(double px, double size) {
        return (int) Math.min(450, Math.round(px * 1000 / size));
    }
}
