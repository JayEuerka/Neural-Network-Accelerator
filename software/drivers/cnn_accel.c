/**
 * @file cnn_accel.c
 * @brief CNN Accelerator Driver Implementation
 * @date 2025-11-24
 */

#include "cnn_accel.h"
#include <string.h>

/* ==================== Initialization and Control ==================== */

int cnn_accel_init(cnn_accel_t *accel, uint32_t base_addr) {
    if (accel == NULL) {
        return -1;
    }

    memset(accel, 0, sizeof(cnn_accel_t));
    accel->base_addr = base_addr;
    accel->task_done = false;
    accel->order_count = 0;

    // Reset accelerator
    cnn_accel_reset(accel);

    // Clear and disable all interrupts
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_INTR_ENABLE, 0);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_INTR_STATUS, 0xFFFFFFFF);

    return 0;
}

void cnn_accel_reset(cnn_accel_t *accel) {
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_ACCELERATOR_RESTART, 1);
    accel->task_done = false;
    accel->order_count = 0;
}

void cnn_accel_refresh_orders(cnn_accel_t *accel) {
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_REFRESH_ORDER, 1);
}

void cnn_accel_enable_interrupt(cnn_accel_t *accel, uint32_t mask) {
    uint32_t current = cnn_accel_read_reg(accel, CNN_ACCEL_REG_INTR_ENABLE);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_INTR_ENABLE, current | mask);
}

void cnn_accel_disable_interrupt(cnn_accel_t *accel, uint32_t mask) {
    uint32_t current = cnn_accel_read_reg(accel, CNN_ACCEL_REG_INTR_ENABLE);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_INTR_ENABLE, current & ~mask);
}

uint32_t cnn_accel_get_interrupt_status(cnn_accel_t *accel) {
    return cnn_accel_read_reg(accel, CNN_ACCEL_REG_INTR_STATUS);
}

void cnn_accel_clear_interrupt(cnn_accel_t *accel, uint32_t mask) {
    // Write-1-to-clear
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_INTR_STATUS, mask);
}

/* ==================== Layer Configuration ==================== */

void cnn_accel_push_layer(cnn_accel_t *accel, const cnn_layer_config_t *config) {
    // Write all configuration registers
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_ORDER, config->order);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FIBA, config->fiba);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FIPN, config->fipn);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FOPN, config->fopn);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FDP, config->fdp);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FPN, config->fpn);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_ROWS, config->rows);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_COLS, config->cols);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_WQS, config->wqs);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FIQS, config->fiqs);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_FOQS, config->foqs);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_MS, config->ms);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_RETAD, config->retad);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_RETPN, config->retpn);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_PADS, config->pads);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_WLEN, config->wlen);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_ACT, config->act);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_ID, config->id);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_NEGTH, config->negth);
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_OPTV, config->optv);

    // Push the order
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_PUSH_ORDER, 1);
}

void cnn_accel_start_task(cnn_accel_t *accel) {
    accel->task_done = false;
    cnn_accel_write_reg(accel, CNN_ACCEL_REG_TASK_START, 1);
}

bool cnn_accel_is_task_done(cnn_accel_t *accel) {
    return cnn_accel_read_reg(accel, CNN_ACCEL_REG_TASK_DONE) != 0;
}

int cnn_accel_wait_task(cnn_accel_t *accel, uint32_t timeout_ms) {
    // Simple polling implementation
    // In a real system, you might want to use a timer
    volatile uint32_t timeout_counter = timeout_ms * 10000;  // Rough estimate

    if (timeout_ms == 0) {
        // Infinite wait
        while (!cnn_accel_is_task_done(accel)) {
            // Wait
        }
        return 0;
    }

    // Wait with timeout
    while (!cnn_accel_is_task_done(accel)) {
        if (timeout_counter > 0) {
            timeout_counter--;
        } else {
            return -1;  // Timeout
        }
    }

    return 0;
}

/* ==================== Status and Debug ==================== */

uint32_t cnn_accel_get_status(cnn_accel_t *accel) {
    return cnn_accel_read_reg(accel, CNN_ACCEL_REG_STATUS);
}

bool cnn_accel_is_busy(cnn_accel_t *accel) {
    return (cnn_accel_get_status(accel) & CNN_STATUS_BUSY) != 0;
}

uint32_t cnn_accel_get_task_state(cnn_accel_t *accel) {
    return cnn_accel_get_status(accel) & CNN_STATUS_TASK_STATE_MASK;
}

uint32_t cnn_accel_get_order_count(cnn_accel_t *accel) {
    uint32_t status = cnn_accel_get_status(accel);
    return (status & CNN_STATUS_ORDER_CNT_MASK) >> CNN_STATUS_ORDER_CNT_SHIFT;
}

/* ==================== Interrupt Handler ==================== */

void cnn_accel_interrupt_handler(cnn_accel_t *accel) {
    uint32_t status = cnn_accel_get_interrupt_status(accel);

    if (status & CNN_INTR_TASK_DONE) {
        accel->task_done = true;
    }

    if (status & CNN_INTR_ORDER_DONE) {
        accel->order_count = cnn_accel_get_order_count(accel);
    }

    // Clear all interrupts
    cnn_accel_clear_interrupt(accel, status);
}
