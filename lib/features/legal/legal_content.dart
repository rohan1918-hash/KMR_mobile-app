/// All customer-facing legal / policy content shown inside the app.
///
/// Razorpay (and the Play Store) require these to be reachable in-app:
/// Terms & Conditions, Privacy Policy, Refund & Cancellation, Shipping &
/// Delivery, and Contact Us.
///
/// ── EDIT THESE BUSINESS DETAILS IN ONE PLACE ────────────────────────────────
/// Everything below is generated from this block, so update it here only.
class BusinessInfo {
  static const appName       = 'Valley Rush';
  static const legalName     = 'Valley Rush';
  static const supportEmail  = 'rushvalley07@gmail.com';
  static const supportPhone  = '+91 86818 49494';
  static const addressLine1  = 'Valley Rush';
  static const addressLine2  = 'Chennai, Tamil Nadu, India';
  static const supportHours  = 'Monday to Saturday, 9:00 AM – 7:00 PM IST';
  static const lastUpdated   = '14 August 2026';
}

class PolicyDoc {
  final String title;
  final String subtitle;
  final List<PolicySection> sections;
  const PolicyDoc({required this.title, required this.subtitle, required this.sections});
}

class PolicySection {
  final String heading;
  final String body;
  const PolicySection(this.heading, this.body);
}

// ── Terms & Conditions ──────────────────────────────────────────────────────
const termsDoc = PolicyDoc(
  title: 'Terms & Conditions',
  subtitle: 'Last updated ${BusinessInfo.lastUpdated}',
  sections: [
    PolicySection('1. About these terms',
        'These Terms & Conditions govern your use of the ${BusinessInfo.appName} mobile application and services '
        '(the "Platform"), operated by ${BusinessInfo.legalName}. By creating an account, browsing, or placing an '
        'order you agree to these terms. If you do not agree, please do not use the Platform.'),
    PolicySection('2. Who we are',
        '${BusinessInfo.appName} is an online marketplace that connects customers with independent sellers '
        '("Vendors"). Products listed on the Platform are sold by these Vendors. We provide the technology '
        'platform, order management, payment processing and delivery coordination.'),
    PolicySection('3. Eligibility and your account',
        'You must be at least 18 years old, or use the Platform under the supervision of a parent or legal '
        'guardian. You are responsible for keeping your login credentials confidential and for all activity that '
        'happens under your account. Please notify us immediately if you suspect unauthorised use.'),
    PolicySection('4. Product listings and pricing',
        'Product descriptions, images and prices are provided by Vendors and may change without notice. We make '
        'reasonable efforts to ensure accuracy but do not warrant that listings are error-free. All prices are '
        'shown in Indian Rupees (INR) and are inclusive of applicable GST. Delivery fees are shown separately '
        'before you confirm an order.'),
    PolicySection('5. Orders',
        'Placing an order is an offer to purchase. An order is confirmed only after successful payment (for '
        'prepaid orders) or after confirmation by us (for Cash on Delivery). We may decline or cancel an order '
        'if the item is unavailable, if there is a pricing or listing error, if the delivery address is outside '
        'our service area, or if we suspect fraudulent activity.'),
    PolicySection('6. Payments',
        'Payments are processed through Razorpay, a PCI-DSS compliant payment gateway. We accept UPI, debit and '
        'credit cards, net banking, wallets, and Cash on Delivery where available. We do not store your complete '
        'card or banking credentials on our servers. For Cash on Delivery, payment may be collected in cash or '
        'via a UPI QR code presented by the delivery partner at your doorstep.'),
    PolicySection('7. Delivery',
        'Delivery timelines shown in the app are estimates and may vary due to weather, traffic, serviceability '
        'or other factors outside our control. Please refer to our Shipping & Delivery Policy for details.'),
    PolicySection('8. Cancellations, returns and refunds',
        'Cancellation and refund rights are described in our Cancellation & Refund Policy, which forms part of '
        'these terms.'),
    PolicySection('9. Acceptable use',
        'You agree not to misuse the Platform, including by attempting to gain unauthorised access, interfering '
        'with its operation, scraping data, submitting false orders, or using it for any unlawful purpose.'),
    PolicySection('10. Intellectual property',
        'The ${BusinessInfo.appName} name, logo, application design and content are owned by us or our licensors '
        'and may not be copied or reused without written permission.'),
    PolicySection('11. Limitation of liability',
        'To the maximum extent permitted by law, our liability arising out of or relating to your use of the '
        'Platform is limited to the value of the order giving rise to the claim. We are not liable for indirect '
        'or consequential losses.'),
    PolicySection('12. Changes to these terms',
        'We may update these terms from time to time. The updated version will be published in the app with a '
        'revised "last updated" date. Continued use after changes means you accept the revised terms.'),
    PolicySection('13. Governing law',
        'These terms are governed by the laws of India. Courts at Chennai, Tamil Nadu shall have exclusive '
        'jurisdiction over any disputes.'),
    PolicySection('14. Contact',
        'For any questions about these terms, contact us at ${BusinessInfo.supportEmail} or '
        '${BusinessInfo.supportPhone}.'),
  ],
);

// ── Privacy Policy ──────────────────────────────────────────────────────────
const privacyDoc = PolicyDoc(
  title: 'Privacy Policy',
  subtitle: 'Last updated ${BusinessInfo.lastUpdated}',
  sections: [
    PolicySection('1. Introduction',
        '${BusinessInfo.legalName} ("we", "us") respects your privacy. This policy explains what personal data we '
        'collect through the ${BusinessInfo.appName} app, why we collect it, and the choices you have.'),
    PolicySection('2. Information we collect',
        'Account details: your name, email address, phone number and password (stored encrypted).\n\n'
        'Order and delivery details: delivery addresses, order history, and delivery location coordinates where '
        'you choose to share them.\n\n'
        'Payment information: payments are processed by Razorpay. We receive a payment reference and status. We '
        'do not store complete card numbers, CVV or UPI credentials.\n\n'
        'Usage data: products viewed and ordered, used to show recommendations such as "Recently Viewed" and '
        '"Most Ordered".\n\n'
        'Device data: device token for push notifications, app version and basic diagnostics.\n\n'
        'Support content: messages and images you send to our support team.'),
    PolicySection('3. How we use your information',
        'To create and manage your account; to process orders, payments and refunds; to assign delivery partners '
        'and provide order tracking; to send order and delivery notifications by push, email or SMS; to provide '
        'customer support; to personalise product recommendations; to detect and prevent fraud; and to comply '
        'with legal obligations.'),
    PolicySection('4. Sharing your information',
        'We share only what is necessary: with Vendors, to fulfil your order; with delivery partners, the '
        'delivery name, address and phone required to deliver; with Razorpay, to process payments and vendor '
        'settlements; with infrastructure providers such as cloud hosting, storage, email, SMS and push '
        'notification services; and with authorities where required by law. We do not sell your personal data.'),
    PolicySection('5. Data storage and security',
        'Data is stored on secured cloud infrastructure. Passwords are hashed, connections use HTTPS, and '
        'sensitive documents such as delivery-partner KYC are kept in private storage accessible only through '
        'short-lived, signed links. No method of transmission is completely secure, but we take reasonable '
        'technical and organisational measures to protect your data.'),
    PolicySection('6. Data retention',
        'We retain account and order records for as long as your account is active and thereafter as required for '
        'tax, accounting and legal purposes. You may request deletion of your account at any time.'),
    PolicySection('7. Your rights',
        'You may access and update your profile and addresses in the app, request a copy of your data, request '
        'correction or deletion, and opt out of promotional messages. To exercise these rights, contact '
        '${BusinessInfo.supportEmail}.'),
    PolicySection('8. Permissions we request',
        'Location: to detect your delivery address and to show accurate delivery estimates. Camera and photos: to '
        'upload profile images or images attached to a support request. Notifications: to send order and delivery '
        'updates. You can revoke these permissions in your device settings at any time.'),
    PolicySection('9. Children',
        'The Platform is not directed at children under 18 and we do not knowingly collect their personal data.'),
    PolicySection('10. Changes to this policy',
        'We may update this policy; the revised version will be published in the app with a new "last updated" '
        'date.'),
    PolicySection('11. Contact',
        'Questions or privacy requests: ${BusinessInfo.supportEmail}, ${BusinessInfo.supportPhone}.'),
  ],
);

// ── Cancellation & Refund Policy ────────────────────────────────────────────
const refundDoc = PolicyDoc(
  title: 'Cancellation & Refund Policy',
  subtitle: 'Last updated ${BusinessInfo.lastUpdated}',
  sections: [
    PolicySection('1. Cancelling an order',
        'You can cancel an order free of charge from the order details screen at any time before it is handed to '
        'a delivery partner (that is, before the status changes to "Out for Delivery"). Once a delivery partner '
        'is on the way, the order can no longer be cancelled in the app.'),
    PolicySection('2. Cancellation by us',
        'We may cancel an order if the item is out of stock, if the delivery address is not serviceable, if a '
        'pricing or listing error is discovered, or if the order is suspected to be fraudulent. If we cancel a '
        'prepaid order, the full amount is refunded.'),
    PolicySection('3. Returns and replacements',
        'If an item arrives damaged, defective, expired, or is not what you ordered, raise a request from the '
        'order details screen within 48 hours of delivery. Please keep the item, its packaging and the invoice. '
        'Perishable goods, personal-care items that have been opened, and made-to-order items can only be '
        'returned if they arrive damaged or incorrect.'),
    PolicySection('4. How refunds are issued',
        'Approved refunds are issued to the original payment method. Refunds are initiated within 1–2 business '
        'days of approval and typically reach your account within 5–7 business days, depending on your bank or '
        'UPI provider. For Cash on Delivery orders, refunds are made to a bank account or UPI ID that you '
        'provide.'),
    PolicySection('5. Delivery fees',
        'Delivery fees are refunded when the entire order is cancelled before dispatch, or when the order is '
        'cancelled by us, or when the item delivered was damaged or incorrect.'),
    PolicySection('6. Failed or duplicate payments',
        'If an amount is debited but the order is not confirmed, the payment is automatically reversed by the '
        'payment gateway, usually within 5–7 business days. If it is not, contact us with the transaction '
        'reference and we will resolve it.'),
    PolicySection('7. How to reach us',
        'Use "Need help with this order?" in the order details screen to chat with our support team, or contact '
        '${BusinessInfo.supportEmail} / ${BusinessInfo.supportPhone}.'),
  ],
);

// ── Shipping & Delivery Policy ──────────────────────────────────────────────
const shippingDoc = PolicyDoc(
  title: 'Shipping & Delivery Policy',
  subtitle: 'Last updated ${BusinessInfo.lastUpdated}',
  sections: [
    PolicySection('1. Service area',
        'We currently deliver within our serviceable areas in and around Chennai, Tamil Nadu. Serviceability is '
        'confirmed by your delivery pincode at checkout.'),
    PolicySection('2. Delivery timelines',
        'Estimated delivery time is shown on the order details screen as "Arriving by". Most orders are delivered '
        'within approximately 24 hours of confirmation. Once a delivery partner picks up your order, the estimate '
        'is refined based on distance and live progress. Timelines are estimates and may be affected by weather, '
        'traffic, or other conditions outside our control.'),
    PolicySection('3. Delivery charges',
        'Delivery is charged per order and is calculated from the delivery distance: a base fee covers the first '
        'few kilometres, with a per-kilometre charge beyond that. A surge fee may apply during peak hours or '
        'adverse weather. The exact delivery fee is always shown in the price breakdown before you pay.'),
    PolicySection('4. Order tracking',
        'You can track your order status in the app at every step: Placed, Confirmed, Packed, Out for Delivery '
        'and Delivered. We also send push notifications as the status changes.'),
    PolicySection('5. Delivery confirmation',
        'On delivery, our delivery partner captures a photograph of the delivered order as proof of delivery. For '
        'Cash on Delivery orders, payment is collected in cash or through a UPI QR code shown by the delivery '
        'partner before the order is marked delivered.'),
    PolicySection('6. Failed delivery attempts',
        'Please ensure someone is available at the delivery address and that the phone number on the order is '
        'reachable. If delivery cannot be completed because the address is incorrect or nobody is available, we '
        'will attempt to contact you. Repeated failed attempts may result in the order being returned and, for '
        'prepaid orders, refunded after deducting applicable delivery costs.'),
    PolicySection('7. Contact',
        'For delivery-related queries, contact ${BusinessInfo.supportEmail} or ${BusinessInfo.supportPhone}.'),
  ],
);

/// Convenience list used by the Legal & Policies hub.
const allPolicies = <PolicyDoc>[termsDoc, privacyDoc, refundDoc, shippingDoc];
