package com.buysell.api.listing;

import com.buysell.api.user.User;
import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

@Entity
@Table(name = "listings")
public class Listing {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "seller_id", updatable = false)
    private User seller;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "category_id")
    private Category category;
    private String name;
    private String itemType;
    private String brand;
    @Enumerated(EnumType.STRING)
    @Column(name = "item_condition")
    private Condition condition;
    private String usageDetails;
    private String description;
    private BigDecimal price;
    private boolean negotiable;
    private String city;
    private Double latitude;
    private Double longitude;
    private String contactPhone;
    private String contactEmail;
    private boolean whatsapp;
    @Enumerated(EnumType.STRING)
    private Status status = Status.ACTIVE;
    private boolean featured;
    @Column(insertable = false, updatable = false)
    private long views;
    @Column(updatable = false)
    private Instant createdAt = Instant.now();
    @OneToMany(mappedBy = "listing", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("id")
    private List<ListingImage> images = new ArrayList<>();

    public Long getId() { return id; }
    public User getSeller() { return seller; }
    public void setSeller(User v) { seller = v; }
    public Category getCategory() { return category; }
    public void setCategory(Category v) { category = v; }
    public String getName() { return name; }
    public void setName(String v) { name = v; }
    public String getItemType() { return itemType; }
    public void setItemType(String v) { itemType = v; }
    public String getBrand() { return brand; }
    public void setBrand(String v) { brand = v; }
    public Condition getCondition() { return condition; }
    public void setCondition(Condition v) { condition = v; }
    public String getUsageDetails() { return usageDetails; }
    public void setUsageDetails(String v) { usageDetails = v; }
    public String getDescription() { return description; }
    public void setDescription(String v) { description = v; }
    public BigDecimal getPrice() { return price; }
    public void setPrice(BigDecimal v) { price = v; }
    public boolean isNegotiable() { return negotiable; }
    public void setNegotiable(boolean v) { negotiable = v; }
    public String getCity() { return city; }
    public void setCity(String v) { city = v; }
    public Double getLatitude() { return latitude; }
    public Double getLongitude() { return longitude; }
    public void setLocation(Double lat, Double lng) { latitude = lat; longitude = lng; }
    public String getContactPhone() { return contactPhone; }
    public void setContactPhone(String v) { contactPhone = v; }
    public String getContactEmail() { return contactEmail; }
    public void setContactEmail(String v) { contactEmail = v; }
    public boolean isWhatsapp() { return whatsapp; }
    public void setWhatsapp(boolean v) { whatsapp = v; }
    public Status getStatus() { return status; }
    public void setStatus(Status v) { status = v; }
    public boolean isFeatured() { return featured; }
    public void setFeatured(boolean v) { featured = v; }
    public long getViews() { return views; }
    public Instant getCreatedAt() { return createdAt; }
    public List<ListingImage> getImages() { return images; }
}
