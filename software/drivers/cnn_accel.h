/**
 * @file cnn_accel.h
 * @brief CNN Accelerator Driver for MicroBlaze
 * @date 2025-11-24
 *
 * This driver provides C API for controlling the CNN accelerator
 * from MicroBlaze soft processor.
 */

#ifndef CNN_ACCEL_H
#define CNN_ACCEL_H

#include <stdint.h>
#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * @defgroup CNN_ACCEL_REGS Register Offsets
 * @{
 */
#define CNN_ACCEL_REG_ORDER             0x00    /**< Operation type */
#define CNN_ACCEL_REG_FIBA              0x04    /**< Feature input base address */
#define CNN_ACCEL_REG_FIPN              0x08    /**< Input patch number */
#define CNN_ACCEL_REG_FOPN              0x0C    /**< Output patch number */
#define CNN_ACCEL_REG_FDP               0x10    /**< Feature double patch */
#define CNN_ACCEL_REG_FPN               0x14    /**< Feature patch number */
#define CNN_ACCEL_REG_ROWS              0x18    /**< Row size */
#define CNN_ACCEL_REG_COLS              0x1C    /**< Column size */
#define CNN_ACCEL_REG_WQS               0x20    /**< Weight quantization size */
#define CNN_ACCEL_REG_FIQS              0x24    /**< Feature input quantization size */
#define CNN_ACCEL_REG_FOQS              0x28    /**< Feature output quantization size */
#define CNN_ACCEL_REG_MS                0x2C    /**< Mask stride */
#define CNN_ACCEL_REG_RETAD             0x30    /**< Return address */
#define CNN_ACCEL_REG_RETPN             0x34    /**< Return patch number */
#define CNN_ACCEL_REG_PADS              0x38    /**< Padding size */
#define CNN_ACCEL_REG_WLEN              0x3C    /**< Weight length */
#define CNN_ACCEL_REG_ACT               0x40    /**< Activation enable */
#define CNN_ACCEL_REG_ID                0x44    /**< Instruction ID */
#define CNN_ACCEL_REG_PUSH_ORDER        0x48    /**< Push order (write-only) */
#define CNN_ACCEL_REG_TASK_START        0x50    /**< Task start (write-only) */
#define CNN_ACCEL_REG_REFRESH_ORDER     0x54    /**< Refresh order (write-only) */
#define CNN_ACCEL_REG_ACCELERATOR_RESTART 0x64  /**< Accelerator restart (write-only) */
#define CNN_ACCEL_REG_NEGTH             0x68    /**< Negative threshold */
#define CNN_ACCEL_REG_OPTV              0x70    /**< Output to video */
#define CNN_ACCEL_REG_STATUS            0x80    /**< Status register (read-only) */
#define CNN_ACCEL_REG_INTR_STATUS       0x84    /**< Interrupt status */
#define CNN_ACCEL_REG_INTR_ENABLE       0x88    /**< Interrupt enable */
#define CNN_ACCEL_REG_TASK_DONE         0x8C    /**< Task done (read-only) */
/** @} */

/**
 * @defgroup CNN_ACCEL_ORDER_TYPES Order Types
 * @{
 */
#define CNN_ORDER_IDLE          0    /**< Idle state */
#define CNN_ORDER_CONVOLUTION   1    /**< Convolution operation */
#define CNN_ORDER_ADD           2    /**< Addition operation */
#define CNN_ORDER_MAXPOOL       3    /**< Max pooling operation */
#define CNN_ORDER_UPSAMPLE      4    /**< Upsample operation */
#define CNN_ORDER_FINISH        5    /**< Finish operation */
/** @} */

/**
 * @defgroup CNN_ACCEL_STATUS Status Register Bits
 * @{
 */
#define CNN_STATUS_TASK_STATE_MASK      0x07    /**< Task state [2:0] */
#define CNN_STATUS_CONV_STATE_MASK      0x38    /**< Conv state [5:3] */
#define CNN_STATUS_BUSY                 0x40    /**< Busy flag */
#define CNN_STATUS_ERROR                0x80    /**< Error flag */
#define CNN_STATUS_ORDER_CNT_SHIFT      8       /**< Order count shift */
#define CNN_STATUS_ORDER_CNT_MASK       0xFF00  /**< Order count [15:8] */
/** @} */

/**
 * @defgroup CNN_ACCEL_INTR Interrupt Bits
 * @{
 */
#define CNN_INTR_TASK_DONE      (1 << 0)    /**< Task done interrupt */
#define CNN_INTR_ORDER_DONE     (1 << 1)    /**< Order done interrupt */
#define CNN_INTR_ERROR          (1 << 2)    /**< Error interrupt */
/** @} */

/**
 * @defgroup CNN_ACCEL_DDR DDR Memory Layout
 * @{
 */
#define DDR_BASE_ADDR           0x80000000  /**< DDR base address */
#define DDR_MB_RESERVED         0x01000000  /**< MicroBlaze reserved (16MB) */
#define DDR_INPUT_BASE          0x81000000  /**< Input image base */
#define DDR_INPUT_SIZE          0x01000000  /**< Input size (16MB) */
#define DDR_WEIGHT_BASE         0x82000000  /**< Weight and bias base */
#define DDR_WEIGHT_SIZE         0x02000000  /**< Weight size (32MB) */
#define DDR_FEATURE_BASE        0x84000000  /**< Feature map base */
#define DDR_FEATURE_SIZE        0x08000000  /**< Feature size (128MB) */
#define DDR_OUTPUT_BASE         0x8C000000  /**< Output base */
#define DDR_OUTPUT_SIZE         0x01000000  /**< Output size (16MB) */
/** @} */

/**
 * @brief CNN Accelerator instance structure
 */
typedef struct {
    uint32_t base_addr;         /**< Base address of accelerator */
    volatile bool task_done;    /**< Task completion flag */
    uint32_t order_count;       /**< Number of orders processed */
} cnn_accel_t;

/**
 * @brief Layer configuration structure
 */
typedef struct {
    uint32_t order;             /**< Operation type */
    uint32_t fiba;              /**< Feature input base address */
    uint32_t fipn;              /**< Input patch number */
    uint32_t fopn;              /**< Output patch number */
    uint32_t fdp;               /**< Feature double patch */
    uint32_t fpn;               /**< Feature patch number */
    uint32_t rows;              /**< Row size */
    uint32_t cols;              /**< Column size */
    uint32_t wqs;               /**< Weight quantization size */
    uint32_t fiqs;              /**< Feature input quantization size */
    uint32_t foqs;              /**< Feature output quantization size */
    uint32_t ms;                /**< Mask stride */
    uint32_t retad;             /**< Return address */
    uint32_t retpn;             /**< Return patch number */
    uint32_t pads;              /**< Padding size */
    uint32_t wlen;              /**< Weight length */
    uint32_t act;               /**< Activation enable */
    uint32_t id;                /**< Instruction ID */
    int32_t  negth;             /**< Negative threshold (signed) */
    uint32_t optv;              /**< Output to video */
} cnn_layer_config_t;

/* ==================== Low-level Register Access ==================== */

/**
 * @brief Write to accelerator register
 * @param accel Accelerator instance
 * @param offset Register offset
 * @param value Value to write
 */
static inline void cnn_accel_write_reg(cnn_accel_t *accel, uint32_t offset, uint32_t value) {
    *((volatile uint32_t *)(accel->base_addr + offset)) = value;
}

/**
 * @brief Read from accelerator register
 * @param accel Accelerator instance
 * @param offset Register offset
 * @return Register value
 */
static inline uint32_t cnn_accel_read_reg(cnn_accel_t *accel, uint32_t offset) {
    return *((volatile uint32_t *)(accel->base_addr + offset));
}

/* ==================== Initialization and Control ==================== */

/**
 * @brief Initialize CNN accelerator
 * @param accel Accelerator instance
 * @param base_addr Base address of accelerator
 * @return 0 on success, -1 on failure
 */
int cnn_accel_init(cnn_accel_t *accel, uint32_t base_addr);

/**
 * @brief Reset accelerator
 * @param accel Accelerator instance
 */
void cnn_accel_reset(cnn_accel_t *accel);

/**
 * @brief Refresh order queue
 * @param accel Accelerator instance
 */
void cnn_accel_refresh_orders(cnn_accel_t *accel);

/**
 * @brief Enable interrupts
 * @param accel Accelerator instance
 * @param mask Interrupt mask (combination of CNN_INTR_*)
 */
void cnn_accel_enable_interrupt(cnn_accel_t *accel, uint32_t mask);

/**
 * @brief Disable interrupts
 * @param accel Accelerator instance
 * @param mask Interrupt mask (combination of CNN_INTR_*)
 */
void cnn_accel_disable_interrupt(cnn_accel_t *accel, uint32_t mask);

/**
 * @brief Get interrupt status
 * @param accel Accelerator instance
 * @return Interrupt status bits
 */
uint32_t cnn_accel_get_interrupt_status(cnn_accel_t *accel);

/**
 * @brief Clear interrupt status
 * @param accel Accelerator instance
 * @param mask Interrupt bits to clear
 */
void cnn_accel_clear_interrupt(cnn_accel_t *accel, uint32_t mask);

/* ==================== Layer Configuration ==================== */

/**
 * @brief Configure and push a layer
 * @param accel Accelerator instance
 * @param config Layer configuration
 */
void cnn_accel_push_layer(cnn_accel_t *accel, const cnn_layer_config_t *config);

/**
 * @brief Start task execution
 * @param accel Accelerator instance
 */
void cnn_accel_start_task(cnn_accel_t *accel);

/**
 * @brief Check if task is done
 * @param accel Accelerator instance
 * @return true if done, false otherwise
 */
bool cnn_accel_is_task_done(cnn_accel_t *accel);

/**
 * @brief Wait for task completion (polling)
 * @param accel Accelerator instance
 * @param timeout_ms Timeout in milliseconds (0 for infinite)
 * @return 0 on success, -1 on timeout
 */
int cnn_accel_wait_task(cnn_accel_t *accel, uint32_t timeout_ms);

/* ==================== Status and Debug ==================== */

/**
 * @brief Get accelerator status
 * @param accel Accelerator instance
 * @return Status register value
 */
uint32_t cnn_accel_get_status(cnn_accel_t *accel);

/**
 * @brief Check if accelerator is busy
 * @param accel Accelerator instance
 * @return true if busy, false otherwise
 */
bool cnn_accel_is_busy(cnn_accel_t *accel);

/**
 * @brief Get current task state
 * @param accel Accelerator instance
 * @return Task state value
 */
uint32_t cnn_accel_get_task_state(cnn_accel_t *accel);

/**
 * @brief Get order count
 * @param accel Accelerator instance
 * @return Number of completed orders
 */
uint32_t cnn_accel_get_order_count(cnn_accel_t *accel);

/* ==================== Helper Functions ==================== */

/**
 * @brief Calculate standardized storage space
 * @param width Feature map width
 * @param height Feature map height
 * @return Number of patches required
 */
static inline uint32_t cnn_calc_patch_num(uint32_t width, uint32_t height) {
    return ((width * height + 255) / 256);
}

/**
 * @brief Calculate memory size for feature map
 * @param width Feature map width
 * @param height Feature map height
 * @param channels Number of channels
 * @return Memory size in bytes
 */
static inline uint32_t cnn_calc_feature_size(uint32_t width, uint32_t height, uint32_t channels) {
    uint32_t patch_num = cnn_calc_patch_num(width, height);
    uint32_t channel_groups = (channels + 7) / 8;  // 8 channels per group
    return patch_num * 4096 * channel_groups;      // 4KB per patch
}

/**
 * @brief Quantize floating point value
 * @param value Floating point value
 * @param bits Number of quantization bits
 * @return Quantized integer value
 */
static inline int32_t cnn_quantize(float value, uint32_t bits) {
    int32_t scale = 1 << bits;
    return (int32_t)(value * scale);
}

/**
 * @brief Dequantize integer value
 * @param value Quantized integer value
 * @param bits Number of quantization bits
 * @return Floating point value
 */
static inline float cnn_dequantize(int32_t value, uint32_t bits) {
    int32_t scale = 1 << bits;
    return (float)value / scale;
}

/* ==================== Interrupt Handler ==================== */

/**
 * @brief Interrupt handler (to be called from ISR)
 * @param accel Accelerator instance
 */
void cnn_accel_interrupt_handler(cnn_accel_t *accel);

#ifdef __cplusplus
}
#endif

#endif /* CNN_ACCEL_H */
