#define LED_REG (*(volatile unsigned int *)0x10000000)
#define SW_REG  (*(volatile unsigned int *)0x10000004)

void main(void) {
    while (1) {
        LED_REG = SW_REG;
    }
}
