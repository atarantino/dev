#include QMK_KEYBOARD_H

// Two base layers, used as default layers: only one is active at a time and
// the choice is persisted in EEPROM, so the keyboard remembers the host OS.
enum layers { _WIN, _MAC };

// Keypad key flips the base layer between Windows and macOS.
enum custom_keycodes { HOST_OS = SAFE_RANGE };

static bool is_mac(void) {
    return get_highest_layer(default_layer_state) == _MAC;
}

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [_WIN] = LAYOUT(KC_ESC, KC_F1, KC_F2, KC_F3, KC_F4, KC_F5, KC_F6, KC_F7, KC_F8, KC_F9, KC_F10, KC_F11, KC_F12, KC_PSCR, KC_SCRL, KC_PAUS, HOST_OS, QK_BOOT, KC_EQL, KC_1, KC_2, KC_3, KC_4, KC_5, KC_6, KC_7, KC_8, KC_9, KC_0, KC_MINS, KC_TAB, KC_Q, KC_W, KC_E, KC_R, KC_T, KC_Y, KC_U, KC_I, KC_O, KC_P, KC_BSLS, LCTL_T(KC_CAPS), KC_A, KC_S, KC_D, KC_F, KC_G, KC_H, KC_J, KC_K, KC_L, KC_SCLN, RALT_T(KC_QUOT), KC_LSFT, KC_Z, KC_X, KC_C, KC_V, KC_B, KC_N, KC_M, KC_COMM, KC_DOT, KC_SLSH, KC_RSFT, KC_GRV, KC_INS, KC_LEFT, KC_RGHT, KC_UP, KC_DOWN, KC_LBRC, KC_RBRC, KC_LALT, OSM(MOD_MEH), KC_RCTL, KC_RGUI, KC_HOME, KC_PGUP, KC_BSPC, KC_DEL, KC_END, MEH_T(KC_PGDN), KC_ENT, RCTL_T(KC_SPC)),

    // macOS base: only the keys that differ from _WIN; everything else falls
    // through to _WIN.
    //   Caps position = Cmd on hold, Esc on tap.
    //   Hyper here is Ctrl+Option+Cmd without Shift, so Hyper+Shift chords are free.
    //   Thumbs: Option outer-left, Hyper inner-left, Ctrl inner-right, Hyper
    //   outer-right (above Enter, next to Space, for Hyper + left-hand keys),
    //   Space-hold = Cmd (the Windows Space-hold Ctrl role).
    //   PrtSc = region screenshot, thumb Home/End = line start/end.
    [_MAC] = LAYOUT(
        // Esc, F1-F12, PrtSc, ScrLk, Pause, Keypad, Program
        _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, SGUI(KC_4), _______, _______, _______, _______,
        // number row
        _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______,
        // top row
        _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______,
        // home row
        LGUI_T(KC_ESC), _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______,
        // shift row
        _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______, _______,
        // bottom row
        _______, _______, _______, _______, _______, _______, _______, _______,
        // thumbs: L-outer, L-inner, R-inner, R-outer, L-Home, R-PgUp,
        //         L-Bspc, L-Del, L-End, R-PgDn, R-Enter, R-Space
        KC_LALT, LCAG(KC_NO), KC_RCTL, LCAG(KC_NO), G(KC_LEFT), _______,
        _______, _______, G(KC_RGHT), _______, _______, RGUI_T(KC_SPC))
};

// Num LED = Windows base, Keypad (Compose) LED = macOS base, Scroll stays off.
// Only called once the host is talking to us (LED report or a key press):
// driving these LEDs during early boot sent the controller back into the
// bootloader.
static void update_os_leds(void) {
    bool mac = is_mac();
    gpio_write_pin(LED_NUM_LOCK_PIN,    !mac ? LED_PIN_ON_STATE : !LED_PIN_ON_STATE);
    gpio_write_pin(LED_COMPOSE_PIN,     mac ? LED_PIN_ON_STATE : !LED_PIN_ON_STATE);
    gpio_write_pin(LED_SCROLL_LOCK_PIN, !LED_PIN_ON_STATE);
}

bool process_record_user(uint16_t keycode, keyrecord_t *record) {
    if (keycode == HOST_OS) {
        if (record->event.pressed) {
            set_single_persistent_default_layer(is_mac() ? _WIN : _MAC);
            update_os_leds();
        }
        return false;
    }
    return true;
}

// Caps Lock LED still tracks host caps lock; returning false keeps the host
// from driving the other three LEDs, which are used as OS indicators.
bool led_update_user(led_t led_state) {
    gpio_write_pin(LED_CAPS_LOCK_PIN, led_state.caps_lock ? LED_PIN_ON_STATE : !LED_PIN_ON_STATE);
    update_os_leds();
    return false;
}