const mongoose = require('mongoose');
const Service = require('./models/Service');
require('dotenv').config();

async function checkServices() {
    try {
        await mongoose.connect(process.env.MONGODB_URI);
        console.log('Connected to MongoDB');
        
        const services = await Service.find();
        console.log('TOTAL SERVICES:', services.length);
        services.forEach(s => {
            console.log(`Service: ${s.name}, Category: ${s.category}, ProviderId: ${s.providerId}`);
        });

        process.exit(0);
    } catch (err) {
        console.error(err);
        process.exit(1);
    }
}

checkServices();
