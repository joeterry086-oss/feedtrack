A blockchain-based smart contract system designed to ensure food distribution integrity in school feeding programs. This system provides transparent tracking of food supplies, distribution records, and beneficiary management.

## Overview

FeedTrack is a Clarity smart contract that enables schools, government agencies, and NGOs to:

- Track food inventory and supplies
- Record meal distributions to students
- Manage student beneficiary records
- Monitor program compliance and reporting
- Ensure transparency in food aid distribution

## Features

### Core Functionality
- **Student Registration**: Register students as beneficiaries with unique identifiers
- **Food Inventory Management**: Track available food supplies by type and quantity
- **Meal Distribution**: Record daily meal distributions to registered students
- **Supply Management**: Add new food supplies and track usage
- **Reporting**: Generate distribution reports and statistics
- **Access Control**: Role-based permissions for administrators and staff

### Smart Contract Capabilities
- Immutable distribution records
- Real-time inventory tracking
- Automated compliance checking
- Transparent audit trail
- Efficient gas usage

## Contract Architecture

The `feed-tracker` contract manages:

1. **Student Registry**: Maps student IDs to their registration details
2. **Food Inventory**: Tracks available food types and quantities
3. **Distribution Records**: Immutable log of all meal distributions
4. **Supply Additions**: Records of food supply deliveries
5. **Admin Controls**: Permission management for contract operations

## Installation & Setup

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js (for testing)
- Basic understanding of Clarity language

### Getting Started

1. Clone this repository:
```bash
git clone <repository-url>
cd feedtrack
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage

### Deploy Contract
```bash
clarinet deploy
```

### Key Functions

#### Register Student
```clarity
(contract-call? .feed-tracker register-student u12345 "John Doe" u10)
```

#### Add Food Supply
```clarity
(contract-call? .feed-tracker add-food-supply "rice" u1000)
```

#### Distribute Meal
```clarity
(contract-call? .feed-tracker distribute-meal u12345 "lunch" u1)
```

#### Check Inventory
```clarity
(contract-call? .feed-tracker get-food-inventory "rice")
```

## Data Structures

### Student Record
- `student-id`: Unique identifier
- `name`: Student name
- `grade`: Grade level
- `registration-date`: Block height of registration

### Food Item
- `food-type`: Type of food (rice, beans, etc.)
- `quantity`: Available quantity
- `last-updated`: Last update block height

### Distribution Record
- `distribution-id`: Unique distribution identifier
- `student-id`: Recipient student ID
- `meal-type`: Type of meal (breakfast, lunch, etc.)
- `quantity`: Amount distributed
- `timestamp`: Block height of distribution

## Testing

Run the test suite:
```bash
clarinet test
```

Tests cover:
- Student registration functionality
- Food inventory management
- Meal distribution tracking
- Error handling scenarios
- Access control validation

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or support, please open an issue in the repository.

---

**Built with Clarity on Stacks blockchain**