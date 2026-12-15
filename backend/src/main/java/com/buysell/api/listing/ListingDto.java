package com.buysell.api.listing;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

public record ListingDto(
        Long id, Long sellerId, String sellerName, Short categoryId, String category,
        String name, String itemType, String brand, Condition condition, String usageDetails,
        String description, BigDecimal price, boolean negotiable, String city,
        String contactPhone, String contactEmail, boolean whatsapp,
        Status status, boolean featured, long views, Instant createdAt,
        List<ImageDto> images, boolean favorite, Double latitude, Double longitude) {

    public record ImageDto(Long id, String url) {}

    static ListingDto of(Listing l, boolean favorite) {
        return new ListingDto(l.getId(), l.getSeller().getId(), l.getSeller().getFullName(),
                l.getCategory().getId(), l.getCategory().getName(), l.getName(), l.getItemType(), l.getBrand(),
                l.getCondition(), l.getUsageDetails(), l.getDescription(), l.getPrice(), l.isNegotiable(),
                l.getCity(), l.getContactPhone(), l.getContactEmail(), l.isWhatsapp(), l.getStatus(),
                l.isFeatured(), l.getViews(), l.getCreatedAt(),
                l.getImages().stream().map(i -> new ImageDto(i.getId(), "/api/images/" + i.getFileName())).toList(),
                favorite, l.getLatitude(), l.getLongitude());
    }
}
