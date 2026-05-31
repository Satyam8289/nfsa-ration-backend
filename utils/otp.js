// ================================================================
//  utils/otp.js — OTP Generator + Demo/Live Mode Sender
// ================================================================

const generate = () => {
    return Math.floor(100000 + Math.random() * 900000).toString();
};

const send = async (mobile, otp, purpose = 'OTP') => {
    const otpMode = process.env.OTP_MODE || 'demo';

    if (otpMode === 'demo') {
        console.log('====================================');
        console.log('DEMO OTP MODE');
        console.log('Purpose:', purpose);
        console.log('Mobile:', mobile);
        console.log('OTP:', otp);
        console.log('====================================');

        return {
            success: true,
            mode: 'demo',
            otp,
            message: 'Demo OTP generated successfully'
        };
    }

    /*
      Future live SMS gateway integration:
      MSG91 / Twilio / Firebase Phone Auth

      Live mode me OTP response me expose nahi karna.
    */

    throw new Error('Live OTP provider is not configured');
};

module.exports = {
    generate,
    send
};