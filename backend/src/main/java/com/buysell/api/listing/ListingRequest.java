package com.buysell.api.listing;

import jakarta.validation.constraints.*;
import java.math.BigDecimal;

public record ListingRequest(
        @NotNull Short categoryId,
        @NotBlank @Size(max = 120) String name,
        @NotBlank @Size(max = 60) String itemType,
        @Size(max = 60) String brand,
        @NotNull Condition condition,
        @Size(max = 200) String usageDetails,
        @Size(max = 2000) String description,
        @NotNull @DecimalMin("0") @Digits(integer = 10, fraction = 2) BigDecimal price,
        boolean negotiable,
        @NotBlank @Size(max = 80) String city,
        @NotBlank @Pattern(regexp = "\\+?[0-9]{8,15}", message = "must be 8-15 digits") String contactPhone,
        @Email @Size(max = 255) String contactEmail,
        boolean whatsapp,
        @DecimalMin("-90") @DecimalMax("90") Double latitude,
        @DecimalMin("-180") @DecimalMax("180") Double longitude) {}
