
## Overview

This platform revolutionizes school fundraising by bringing transparency and accountability to educational funding. Every donation is recorded on the blockchain, and all expenditures are tracked with receipts and justifications. Parents and donors can see exactly how their contributions are being used, building trust and encouraging more community support.

## Core Features

### Transparent Campaign Management
- Schools create fundraising campaigns with specific goals and deadlines
- Each campaign has a clear purpose, target amount, and timeline
- Campaign status updates in real-time as donations come in
- Automatic campaign closure when goals are met or deadlines pass

### Donation Tracking
- Every contribution is recorded with donor information and timestamp
- Donors receive unique donation IDs for their records
- Real-time updates on total funds raised per campaign
- Complete donation history accessible to all stakeholders

### Expenditure Accountability
- All spending requires detailed justification and receipt documentation
- School administrators submit expense requests with supporting information
- Expenses are linked to specific campaigns
- Community can verify that funds are used as promised

### Donor Recognition
- Top donors are recognized for their contributions
- Donation milestones and achievements tracked
- Leaderboards encourage community participation
- Privacy options available for anonymous donors

### Financial Transparency
- Real-time balance tracking for each campaign
- Total platform statistics available to everyone
- Historical data preserved permanently on blockchain
- Audit trail for all financial activities

## Technical Architecture

### Smart Contract Functions

**Campaign Creation**
- `create-campaign`: Initialize new fundraising campaigns with goals and deadlines
- Campaign validation ensures all required information is provided

**Donation Processing**
- `donate-to-campaign`: Accept contributions from community members
- Automatic balance updates and donor tracking
- Validation ensures campaigns are active before accepting donations

**Expenditure Management**
- `record-expense`: Document all spending with receipts and justifications
- Expense validation against campaign balances
- Permanent record of fund usage

**Query Functions**
- `get-campaign-details`: Retrieve complete campaign information
- `get-total-donations`: View contribution totals for any campaign
- `get-campaign-balance`: Check remaining funds available
- `get-expense-record`: Access detailed expense information
- `get-donor-contribution`: View individual donor history
- `get-platform-stats`: Overall platform metrics and totals

## Data Structures

### Campaign Record
- Unique campaign identifier
- School name and campaign description
- Target amount and deadline
- Current status (active/completed/expired)
- Creation timestamp
- Total raised to date

### Donation Record
- Campaign reference
- Donor principal
- Donation amount
- Timestamp of contribution
- Unique donation counter

### Expense Record
- Campaign reference
- Expense amount
- Detailed description
- Receipt documentation
- Authorization timestamp
- Spending authority principal

## Usage Workflow

1. **Campaign Launch**: School administrators create campaigns specifying needs, goals, and timelines
2. **Community Support**: Parents and donors contribute funds to campaigns they want to support
3. **Fund Management**: As needs arise, schools record expenses with proper documentation
4. **Continuous Transparency**: All stakeholders monitor progress and verify fund usage
5. **Campaign Completion**: Campaigns close when goals are met or deadlines expire

## Security Features

- Only authorized principals can create campaigns (contract owner)
- Donors must send actual STX tokens with donations
- Expenses cannot exceed available campaign balance
- All data immutably stored on blockchain
- Campaign status prevents donations to closed campaigns

## Benefits

**For Schools**
- Increased fundraising success through transparency
- Simplified fund management and tracking
- Built-in accountability mechanisms
- Enhanced community trust

**For Donors**
- Complete visibility into fund usage
- Confidence that donations reach intended recipients
- Recognition for contributions
- Permanent donation records

**For Community**
- Stronger school-community relationships
- Transparent governance of educational resources
- Encourages broader participation in school funding
- Verifiable impact of contributions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for transactions

### Installation
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to testnet or mainnet using Clarinet deployment plans.

## Future Enhancements

- Multi-signature approval for large expenses
- Donor voting on fund allocation
- Integration with school financial systems
- Mobile app for donation tracking
- Automated reporting and analytics
- Recurring donation support
- Grant matching programs

## License

This project is open source and available for educational institutions to use and modify.
